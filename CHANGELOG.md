# Changelog

All notable changes to Nerd Icons Picker are documented in this file.

## [1.1.0] - 2026-12-25

### Added

- Copy-only clipboard mode (`clipboardMode: "copy"`) that leaves the chosen glyph on the clipboard instead of inserting it, with an in-picker **Copy only (don't paste)** checkbox.
- Recents row shown above the grid when the search is empty, with up to eight icons, click-to-use, and newest-first ordering.
- Numeric shortcuts for recents: `Alt+1`–`Alt+8` by default (`recentsShortcuts: "alt"`), bare `1`–`8` (`"digits"`), or disabled (`"off"`).
- Persistent config in `~/.config/omarchy/nerd-icons.json` (unknown keys preserved) and recents state in `~/.local/state/omarchy/nerd-icons.json`.

### Changed

- Search input ignores Alt/Ctrl/Meta-modified key presses so shortcut combinations do not leak characters into the query.
- Clipboard insertion remains the default: sensitive `wl-copy`, `Shift+Insert` via `wtype`, then the temporary selection is dropped.

### Fixed

- Recents limit now follows the available grid columns after the overlay layout settles.

## [1.0.1] - 2026-12-02

### Fixed

- Qualified `qs.Commons` singleton references (`Color`, `Style`, `Border`, `Util`) for Omarchy 4.5 / 4.6+ (Qt 6.12) compatibility so `QtQuick.Color` cannot shadow them.

## [1.0.0] - 2026-12-01

### Added

- Initial release: fullscreen Nerd Font glyph picker with name filtering, keyboard navigation, mouse selection, and glyph insertion via `wl-copy` and `wtype`.
- Bundled dataset of ~10,600 glyphs generated from a Nerd Font cmap.
- Optional zstd-compressed dataset loader documented in the README.

[1.1.0]: https://github.com/jamerrq/omarchy-nerd-icons-picker/compare/v1.0.1...v1.1.0
[1.0.1]: https://github.com/jamerrq/omarchy-nerd-icons-picker/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/jamerrq/omarchy-nerd-icons-picker/releases/tag/v1.0.0
