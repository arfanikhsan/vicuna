# frozen_string_literal: true

module Vicuna
  # Central registry for the commands of every Vicuna tool.
  #
  # Tools call `Vicuna::Commands.register` when they are loaded. Once all tools
  # are loaded, `build_ui` puts every command into the
  # "Extensions > Vicuna" menu and the "Vicuna" toolbar, grouped per tool.
  #
  # Note: this is named Commands (not UI) so it doesn't shadow SketchUp's ::UI.
  module Commands
    MENU_NAME    = 'Vicuna'
    TOOLBAR_NAME = 'Vicuna'

    # Ordered list of [group_name, [UI::Command, ...]] pairs.
    @groups = {}

    class << self
      # Register a command.
      #
      # @param group   [String] tool name, used to group menu items (submenu).
      # @param name    [String] menu text.
      # @param tooltip [String] toolbar tooltip / status bar text.
      # @param icon    [String, nil] path to an SVG/PNG icon; nil = menu only.
      # @param toolbar [Boolean] also show on the Vicuna toolbar.
      # @param validation [Proc, nil] returns MF_ENABLED / MF_GRAYED.
      # @yield the action to run.
      # @return [UI::Command]
      def register(group:, name:, tooltip: name, icon: nil, toolbar: true,
                   validation: nil, &action)
        raise ArgumentError, 'a block is required' unless action

        command = ::UI::Command.new(name) { safe_call(name, &action) }
        command.tooltip = tooltip
        command.status_bar_text = tooltip
        if icon
          command.small_icon = icon
          command.large_icon = icon
        end
        command.set_validation_proc(&validation) if validation

        (@groups[group] ||= []) << { command: command, toolbar: toolbar && icon }
        command
      end

      # Build the menu and toolbar. Called once from main.rb.
      def build_ui
        menu = ::UI.menu('Extensions').add_submenu(MENU_NAME)
        toolbar = ::UI::Toolbar.new(TOOLBAR_NAME)

        @groups.each_with_index do |(group, entries), index|
          submenu = menu.add_submenu(group)
          entries.each { |entry| submenu.add_item(entry[:command]) }

          toolbar_entries = entries.select { |entry| entry[:toolbar] }
          next if toolbar_entries.empty?

          toolbar.add_separator if index.positive? && toolbar.count.positive?
          toolbar_entries.each { |entry| toolbar.add_item(entry[:command]) }
        end

        # Show on first run; afterwards remember whether the user hid it.
        toolbar.get_last_state == TB_NEVER_SHOWN ? toolbar.show : toolbar.restore
        toolbar
      end

      # Validation proc helper: enabled only when something is selected.
      def selection_required
        proc { Sketchup.active_model.selection.empty? ? MF_GRAYED : MF_ENABLED }
      end

      private

      # Run a command and report errors to the user instead of failing silently.
      def safe_call(name)
        yield
      rescue StandardError => e
        warn "Vicuna: #{name} failed: #{e.class}: #{e.message}\n#{e.backtrace.join("\n")}"
        ::UI.messagebox("#{name} failed:\n#{e.message}\n\nSee the Ruby Console for details.")
      end
    end
  end
end
