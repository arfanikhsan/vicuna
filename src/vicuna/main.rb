# frozen_string_literal: true

# Entry point of the Vicuna extension. Loaded by SketchUp once the extension
# is enabled. Loads the shared core, then every tool, then builds the menu and
# toolbar from the commands the tools registered.

require 'sketchup.rb'

require_relative 'core/commands'
require_relative 'core/geometry'

# --- Tools ------------------------------------------------------------------
# Add one line per tool. Each tool lives in its own folder under tools/ and
# registers its commands with Vicuna::Commands.
require_relative 'tools/bounding_box_dimensions/main'

module Vicuna
  unless file_loaded?(__FILE__)
    Commands.build_ui
    file_loaded(__FILE__)
  end

  # Developer helper: reload all Vicuna Ruby files without restarting
  # SketchUp. Run `Vicuna.reload` in the Ruby Console. Menus and toolbars are
  # not rebuilt (SketchUp cannot remove menu items), but command code is.
  def self.reload
    original_verbose = $VERBOSE
    $VERBOSE = nil
    pattern = File.join(__dir__, '**', '*.rb')
    files = Dir.glob(pattern).reject { |f| File.basename(f) == 'main.rb' && File.dirname(f) == __dir__ }
    files.each { |f| load f }
    files.size
  ensure
    $VERBOSE = original_verbose
  end
end
