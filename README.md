# Vicuna

SketchUp extension package for visual merchandising tools.

## Tools

| Tool | What it does |
| --- | --- |
| **Bounding Box Dimensions** | Draws a dashed bounding box around each selected object and dimensions its width (X), depth (Y) and height (Z). |

Find them under **Extensions › Vicuna** and on the **Vicuna** toolbar.

### Bounding Box Dimensions

1. Select one or more groups, components or loose geometry.
2. Click **Draw Bounding Box Dimensions**.

- Groups and components are measured along their own axes, so rotated objects are measured correctly.
- Loose geometry in the selection gets one shared box.
- Output goes on the **Vicuna Dimensions** tag. Hide that tag to hide every box at once.
- Running it again on the same object replaces that object's old box.
- **Clear All Bounding Boxes** deletes every box the tool drew in the model.
- Dimensions show in the model's units (Model Info › Units).

## Project layout

```
src/
├── vicuna.rb                     # Loader: registers the extension with SketchUp
└── vicuna/
    ├── main.rb                   # Loads core + tools, builds menu/toolbar
    ├── core/
    │   ├── commands.rb           # Shared menu/toolbar command registry
    │   └── geometry.rb           # Shared helpers (tags, attributes, ...)
    └── tools/
        └── bounding_box_dimensions/
            ├── main.rb
            └── icons/bbox_dimensions.svg
```

### Adding a new tool

1. Create `src/vicuna/tools/<tool_name>/main.rb` with a `Vicuna::<ToolName>` module.
2. Register its commands with `Vicuna::Commands.register(group: 'Tool Name', name: ..., icon: ...) { ... }`.
   Put the calls inside an `unless file_loaded?(__FILE__)` block.
3. Add `require_relative 'tools/<tool_name>/main'` to `src/vicuna/main.rb`.

The tool then gets its own submenu under **Extensions › Vicuna** and its own section of the toolbar.

## Development

### Run from source

Have SketchUp load the code straight from this repo. Create a file such as `vicuna_dev.rb` in your SketchUp Plugins folder:

```ruby
# Windows: %AppData%\SketchUp\SketchUp 20XX\SketchUp\Plugins
# macOS:   ~/Library/Application Support/SketchUp 20XX/SketchUp/Plugins
$LOAD_PATH << 'C:/path/to/vicuna/src'
require 'vicuna'
```

After you edit code, run `Vicuna.reload` in **Extensions › Developer › Ruby Console** to reload it without restarting SketchUp. New menu items still need a restart.

### Build an installable `.rbz`

```bash
bundle install
```

```bash
bundle exec rake package
```

This builds `dist/vicuna-<version>.rbz`. Install it through **Extensions › Extension Manager › Install Extension**.

### Checks

```bash
bundle exec rake syntax
```

```bash
bundle exec rubocop
```

The version number is `Vicuna::VERSION` in `src/vicuna.rb`.

Target: SketchUp 2021 and newer. Dashed box edges need SketchUp 2019 or newer.
