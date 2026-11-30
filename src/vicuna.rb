# frozen_string_literal: true

# Vicuna - Visual merchandising tools for SketchUp.
#
# This is the extension loader. SketchUp loads every .rb file in its Plugins
# folder on startup, so this file must stay small: it only registers the
# extension. The real code lives in the `vicuna/` folder and is loaded by
# SketchUp when the extension is enabled (Extension Manager).

require 'sketchup.rb'
require 'extensions.rb'

module Vicuna
  file = __FILE__.dup
  # Handle non-ASCII characters in the path on Windows.
  file.force_encoding('UTF-8') if file.respond_to?(:force_encoding)

  PLUGIN_ID   = File.basename(file, '.*')
  PLUGIN_ROOT = File.dirname(file)
  PLUGIN_DIR  = File.join(PLUGIN_ROOT, PLUGIN_ID)

  EXTENSION_NAME = 'Vicuna'
  VERSION        = '0.1.0'

  unless file_loaded?(file)
    extension = SketchupExtension.new(EXTENSION_NAME, File.join(PLUGIN_DIR, 'main'))
    extension.description = 'Visual merchandising tools for SketchUp: ' \
                            'bounding boxes, dimensions and more.'
    extension.version     = VERSION
    extension.creator     = 'Vicuna'
    extension.copyright   = "#{Time.now.year}, Vicuna"
    Sketchup.register_extension(extension, true)
    file_loaded(file)
  end
end
