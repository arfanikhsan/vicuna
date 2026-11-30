# frozen_string_literal: true

module Vicuna
  # Tool: Bounding Box Dimensions
  #
  # Draws a dashed wireframe bounding box around each selected object and
  # dimensions its Width (red / X), Depth (green / Y) and Height (blue / Z).
  #
  # - Groups and components get a box aligned to their own axes, so rotated
  #   fixtures and products are measured correctly.
  # - Loose geometry in the selection gets one box aligned to the current
  #   context's axes.
  # - Everything is drawn into one group per object on the
  #   "Vicuna Dimensions" tag, so it can be hidden or deleted in one go.
  # - Running it again on the same object replaces its previous box.
  module BoundingBoxDimensions
    TOOL_NAME  = 'Bounding Box Dimensions'
    KIND       = 'bbox_dimensions'
    TAG_NAME   = 'Vicuna Dimensions'
    GROUP_NAME = 'Vicuna Bounding Box'

    # Distance between the object and its dimension lines, as a fraction of
    # the object's largest side, with a minimum so small items stay readable.
    OFFSET_RATIO = 0.15
    MIN_OFFSET   = 1.inch

    # Indices into Geom::BoundingBox#corner:
    #   0 left-front-bottom   1 right-front-bottom
    #   2 left-back-bottom    3 right-back-bottom
    #   4 left-front-top      5 right-front-top
    #   6 left-back-top       7 right-back-top
    BOX_EDGES = [
      [0, 1], [2, 3], [4, 5], [6, 7], # along X
      [0, 2], [1, 3], [4, 6], [5, 7], # along Y
      [0, 4], [1, 5], [2, 6], [3, 7]  # along Z
    ].freeze

    ICON = File.join(__dir__, 'icons', 'bbox_dimensions.svg')

    module_function

    # Command: draw bounding boxes + dimensions for the current selection.
    def draw_for_selection
      model = Sketchup.active_model
      selection = model.selection.to_a.reject { |e| Geometry.generated?(e) }
      if selection.empty?
        ::UI.messagebox('Select one or more objects to dimension.')
        return
      end

      instances = Geometry.instances(selection)
      loose = (selection - instances).select { |e| e.is_a?(Sketchup::Drawingelement) }

      model.start_operation(TOOL_NAME, true)
      entities = model.active_entities
      tag = find_or_create_tag(model)
      created = []

      instances.each do |instance|
        remove_existing(entities, instance.persistent_id)
        group = draw(entities, instance.definition.bounds, instance.transformation, tag)
        next unless group

        Geometry.mark(group, KIND, target: instance.persistent_id)
        group.name = "#{GROUP_NAME} - #{label_for(instance)}"
        created << group
      end

      unless loose.empty?
        bounds = Geom::BoundingBox.new
        loose.each { |e| bounds.add(e.bounds) }
        group = draw(entities, bounds, Geom::Transformation.new, tag)
        if group
          Geometry.mark(group, KIND)
          group.name = "#{GROUP_NAME} - Geometry"
          created << group
        end
      end

      model.commit_operation
      Sketchup.status_text = "Vicuna: dimensioned #{created.size} object(s)."
      created
    rescue StandardError
      model&.abort_operation
      raise
    end

    # Command: remove every bounding box drawn by this tool in the model.
    def clear_all
      model = Sketchup.active_model
      model.start_operation("Clear #{TOOL_NAME}", true)
      count = 0
      Geometry.all_entities(model).each do |entities|
        generated = entities.grep(Sketchup::Group).select { |g| Geometry.generated?(g, KIND) }
        next if generated.empty?

        count += generated.size
        entities.erase_entities(generated)
      end
      model.commit_operation
      Sketchup.status_text = "Vicuna: removed #{count} bounding box(es)."
      count
    rescue StandardError
      model&.abort_operation
      raise
    end

    # Draw one bounding box with its three dimensions.
    #
    # @param entities  [Sketchup::Entities] where to draw.
    # @param bounds    [Geom::BoundingBox] box in local coordinates.
    # @param transform [Geom::Transformation] local -> entities coordinates.
    # @param tag       [Sketchup::Layer]
    # @return [Sketchup::Group, nil] nil if the bounds are empty.
    def draw(entities, bounds, transform, tag)
      return nil if bounds.empty?

      pts = Array.new(8) { |i| bounds.corner(i).transform(transform) }
      width  = pts[0].distance(pts[1])
      depth  = pts[0].distance(pts[2])
      height = pts[0].distance(pts[4])
      return nil if [width, depth, height].max.zero?

      group = entities.add_group
      group.layer = tag
      ents = group.entities

      # Wireframe box (skip zero-length edges for flat objects).
      BOX_EDGES.each do |a, b|
        next if pts[a] == pts[b]

        edge = ents.add_line(pts[a], pts[b])
        edge.layer = tag if edge
      end

      # Dimension lines point away from the object along its own axes.
      offset = [[width, depth, height].max * OFFSET_RATIO, MIN_OFFSET].max
      x_axis = transform.xaxis.normalize
      y_axis = transform.yaxis.normalize
      front = y_axis.reverse
      left  = x_axis.reverse
      front.length = offset
      left.length  = offset
      right = x_axis
      right.length = offset

      add_dimension(ents, pts[0], pts[1], front, tag) # Width  - front, bottom
      add_dimension(ents, pts[1], pts[3], right, tag) # Depth  - right, bottom
      add_dimension(ents, pts[0], pts[4], left,  tag) # Height - front-left corner

      group
    end

    def add_dimension(entities, start_point, end_point, offset, tag)
      return nil if start_point == end_point

      dim = entities.add_dimension_linear(start_point, end_point, offset)
      dim.layer = tag
      dim
    end

    def find_or_create_tag(model)
      tag = Geometry.find_or_create_tag(model, TAG_NAME)
      # Dashed box edges (SketchUp 2019+ supports tag line styles).
      if model.respond_to?(:line_styles) && tag.line_style.nil?
        dashed = model.line_styles['Dash']
        tag.line_style = dashed if dashed
      end
      tag
    end

    # Remove the previous box drawn for the same object, so re-running acts
    # as an update instead of stacking duplicates.
    def remove_existing(entities, persistent_id)
      old = entities.grep(Sketchup::Group).select do |g|
        Geometry.generated?(g, KIND) &&
          g.get_attribute(Geometry::DICTIONARY, 'target') == persistent_id
      end
      entities.erase_entities(old) unless old.empty?
    end

    def label_for(instance)
      return instance.name unless instance.name.empty?

      instance.definition.name
    end

    # --- Commands -------------------------------------------------------------
    unless file_loaded?(__FILE__)
      Commands.register(
        group: TOOL_NAME,
        name: 'Draw Bounding Box Dimensions',
        tooltip: 'Draw a bounding box with width, depth and height dimensions ' \
                 'around the selected objects',
        icon: ICON,
        validation: Commands.selection_required
      ) { draw_for_selection }

      Commands.register(
        group: TOOL_NAME,
        name: 'Clear All Bounding Boxes',
        tooltip: 'Remove every bounding box drawn by Vicuna',
        toolbar: false
      ) { clear_all }

      file_loaded(__FILE__)
    end
  end
end
