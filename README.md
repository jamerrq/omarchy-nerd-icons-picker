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

Type to filter by glyph name (e.g. `vector square`, `arrow left`), use arrows to navigate, Enter to insert (or copy only, if enabled).

When the search is empty, up to eight recently used icons appear in a **Recents** row above the grid. Press `Alt+1`–`Alt+8` (default) or click a recent to use it. Recents are saved newest-first in `$XDG_STATE_HOME/omarchy/nerd-icons.json` (default `~/.local/state/omarchy/nerd-icons.json`) as glyph + name; icons missing from the dataset are skipped.

## Options

### Copy only

Select the **Copy only (don't paste)** checkbox at the bottom of the picker to copy the chosen glyph and leave it on the clipboard instead of pasting it. With it unchecked (the default), the picker briefly copies the glyph as sensitive, sends `Shift+Insert`, then drops that temporary clipboard selection; the glyph is not recorded in clipboard history.

### Config file

Create `~/.config/omarchy/nerd-icons.json`:

```json
{
  "clipboardMode": "insert",
  "recentsShortcuts": "alt"
}
```

- `clipboardMode`: `"insert"` (default) or `"copy"`. The in-picker checkbox toggles this setting and writes it back to the file. Other keys in the file are preserved.
- `recentsShortcuts`: `"alt"` (default; `Alt+1`–`Alt+8` when the search is empty), `"digits"` (`1`–`8` when the search is empty; note plain digits cannot start a search while the matching recent exists), or `"off"` (keep the clickable row without number shortcuts).

Missing files and invalid or unknown values fall back to the defaults.

## Screenshots

![Open picker](assets/screenshots/screenshot-2026-12-25_00-48-39.png)

![Filtering](assets/screenshots/screenshot-2026-12-25_00-50-04.png)

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for version history and release notes.

## Notes

- Theme-aware: colors follow the active Omarchy theme.
- Self-contained insertion helper (`insert.sh`) uses `wl-copy` + `wtype`, the same mechanism as the emoji picker. Copy-only mode uses plain `wl-copy`, so the glyph stays on the clipboard and can appear in clipboard history.
- Dataset: ~10,600 glyphs generated from a Nerd Font cmap.
- Run `node test/test.js` to check dataset filtering, config/recents state, and insert/copy modes.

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
