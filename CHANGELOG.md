# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-12-13

### Added

- "Window Animations" section on the Całestia Nexus page "Window Tiling", right
  under the Magic Lamp toggle: a dropdown with six KWin animation presets that
  are applied to the running compositor immediately.
- Live preview of the selected preset: the mock window opens, minimizes to a
  dock icon, restores and closes with the same curves and timing KWin uses.
  The current phase is shown in a chip; the replay button restarts the cycle.
- The active preset is read back from KWin every time the page opens, so changes
  made in KDE System Settings or by another tool are not overwritten by a stale
  stored value.
- Visible failure when KWin cannot load a requested effect: a shell notification
  plus a fallback to the state KWin reports.
- Russian strings for the new interface, a search row in the generated
  `PageRowIndex.qml`, and a compiled `caelestia_ru.qm`.
- `install.sh` with timestamped backups, `--uninstall`, version warnings and an
  optional shell restart; plus a git patch against Całestia v2.8.0.

### Notes

- Distributed as a patch to the shell, not as a plugin-store plugin. The store
  installs a plugin folder and plugins cannot add rows to a Nexus page; see the
  README.

[Unreleased]: https://github.com/dev-eber/caelestia-window-animations/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/dev-eber/caelestia-window-animations/releases/tag/v1.0.0
