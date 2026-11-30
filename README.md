# Nerd Icons Picker

A fullscreen overlay for searching, copying, and pasting Nerd Font glyphs, modeled on Omarchy's built-in emoji picker.

## Install

```bash
omarchy plugin add https://github.com/jamerrq/omarchy-nerd-icons-picker.git --enable
```

## Usage

Open the picker:

```bash
omarchy-shell shell toggle zafon.nerd-icons
```

Bind it to a key in `~/.config/hypr/bindings.lua`, for example:

```lua
o.bind("SUPER + CTRL + G", "Nerd icons", function()
  omarchy-shell shell toggle zafon.nerd-icons
end)
```

Type to filter by glyph name (e.g. `vector square`, `arrow left`), use arrows to navigate, Enter to insert.

## Screenshots

![Open state](assets/screenshots/screenshot-2026-11-29_23-44-43.png)

![Filtered](assets/screenshots/screenshot-2026-11-29_23-45-38.png)

## Notes

- Theme-aware: colors follow the active Omarchy theme.
- Self-contained insertion helper (`insert.sh`) uses `wl-copy` + `wtype`, the same mechanism as the emoji picker.
- Dataset: ~10,600 glyphs generated from a Nerd Font cmap.


## Optional: smaller install with zstd

The default bundle ships minified JSON (439 KB). To reduce it to ~65 KB:

1. Compress the dataset:
   ```bash
   zstd -19 -o nerd-icons.json.zst nerd-icons.json
   ```

2. Replace the `FileView` path in `NerdIcons.qml` with a loader that runs
   `zstd -dc` and feeds the result to `loadIcons()`. Example using a
   `Process`:

   ```qml
   Process {
     id: decompressor
     command: ["zstd", "-dc", pluginDir + "/nerd-icons.json.zst"]
     stdout: StdioCollector {
       onStreamFinished: root.loadIcons(text)
     }
   }
   ```

3. Remove the plain `nerd-icons.json` (or keep both for fallback).

Decompression adds ~0 ms at runtime; the main cost is the extra dependency on `zstd`.

