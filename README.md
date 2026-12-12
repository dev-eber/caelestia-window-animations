# Window Animations for Całestia

**English** · [Русский](README.ru.md)

Animation presets for KWin's window open/close and minimize animations, embedded
in the Całestia Nexus page **Window Tiling** — right under the *Magic Lamp*
toggle, with a live preview of the animation.

![Window Tiling page](docs/screenshots/ru/page.png)
![Animation preview](docs/screenshots/ru/preview.png)

## Why this is not a plugin-store plugin

The store at `caelestia-kde/plugins` installs a folder into
`~/.config/caelestia/plugins`. A plugin can register bar widgets, background
widgets and declarative settings (`toggle` / `text` / `number` / `enum`), but it
cannot add a row to an existing Nexus page, import QML into one, or patch shell
files when installed. A store copy of this feature could only be a bar widget or
a single enum in the plugin settings — without the in-page preview.

This repository is the shell integration itself: a small patch to the Nexus
page plus the Russian catalog. Store submission is therefore not applicable;
the alternative would be a much smaller bar-widget plugin with a different UX.

## What it adds

* **Animation Set** dropdown under the Magic Lamp toggle: six presets, applied to
  the running KWin the moment one is picked.
* **Animation preview**: a miniature desktop where the window opens, minimizes
  to its dock icon, comes back and closes with the same curves and timing KWin
  uses. The current phase is shown in a chip; the replay button restarts the
  cycle; clicking the miniature does the same.
* The dropdown reflects the **real KWin state**: opening the page asks the
  compositor which effects are loaded, so a change made in KDE System Settings
  (or by another tool) is not overwritten by a stale stored value.
* A failed effect load is **visible**: a shell notification is raised and the
  page falls back to the state KWin reports.
* Russian strings for the new UI.

| Preset | Open/close | Minimize | Duration |
|---|---|---|---|
| Smooth (Плавный) | `scale`, 0.86 | `squash` | 220 ms |
| Quick (Быстрый) | `scale`, 0.92 | `squash` | 140 ms |
| Glide (Скольжение) | `glide` | `squash` | 220 ms |
| Dissolve (Растворение) | `fade` | `squash` | 160 ms |
| Magic Lamp (Волшебная лампа) | `scale`, 0.86 | `magiclamp` | 220 ms |
| No Animation (Без анимации) | — | — | — |

Picking a preset also keeps the existing *Magic Lamp Minimize* switch in sync.

## Requirements

* Całestia **2.8.0** (the patch is generated against commit `f2c96d603adc`).
* KWin 6 with the `scale`, `glide`, `fade`, `magiclamp` and `squash` effects.
* `qdbus6`, `kreadconfig6` and `kwriteconfig6` in `PATH` (KDE tools).

## Install

### Into an installed shell (recommended)

```bash
./install.sh [SHELL_DIR] [--restart] [--no-translations] [--force]
```

`SHELL_DIR` defaults to `~/.config/quickshell/caelestia`. The script:

1. checks the shell version (`.current_version`) and warns outside the 2.8 series;
2. backs up every file it touches to
   `~/.local/state/caelestia-window-animations/backup-<timestamp>`;
3. copies `KrohnkitePage.qml`, `WindowAnimationPreview.qml` and
   `WindowAnimationSets.js`;
4. inserts the **Animation Set** row into the generated `PageRowIndex.qml`
   (search stays working, the rest of the index is untouched);
5. installs the Russian catalog when the target catalog is the 2.8.0 one, and
   otherwise leaves it alone with a warning.

Then restart the shell and open the page:

```bash
systemctl --user restart caelestia-shell.service
qs -p ~/.config/quickshell/caelestia/shell.qml ipc call nexus openPage desktop krohnkite
```

### Into a git checkout (patch)

```bash
git clone https://github.com/caelestia-kde/caelestia
cd caelestia
git checkout v2.8.0
git apply --binary /path/to/patch/window-animations-2.8.0.patch
# then install the shell the way you normally do, e.g. scripts/08-build-shell.sh
```

The patch touches:

| File | Change |
|---|---|
| `shell/modules/nexus/pages/desktop/KrohnkitePage.qml` | the new section, KWin probe and apply processes |
| `shell/modules/nexus/pages/desktop/WindowAnimationPreview.qml` | new preview component |
| `shell/modules/nexus/pages/desktop/WindowAnimationSets.js` | new preset catalog |
| `shell/modules/nexus/PageRowIndex.qml` | generated search row |
| `shell/translations/caelestia_ru.ts` / `.qm` | Russian strings |

## Uninstall

```bash
./install.sh --uninstall
systemctl --user restart caelestia-shell.service
```

The latest backup is restored; files the installer added are removed.

## How it works

Picking a preset writes `[Effect-scale]`, `[Effect-glide]`, `[Effect-fade]`,
`[Effect-magiclamp]` and the `[Plugins]` switches in `kwinrc`, unloads the
effects the preset does not want, loads the ones it does over
`org.kde.KWin.Effects`, and verifies that each requested effect reports loaded
before considering the change done. The preview is a pure function of the cycle
position using the same durations and easing as the KWin effects, so it does not
need synthetic windows.

## Compatibility and updates

A shell update replaces the Nexus page and the generated search index. The patch
is version-specific: keep this repository and reapply it after an update
(`./install.sh` or `git apply`). The installer warns when the target is not the
2.8 series and requires `--force` outside it.

## Verified

* Live on Całestia 2.8.0 / Plasma 6.8.4 / KWin 6.8.4: the section appears under
  the Magic Lamp toggle, the preview cycles through all four phases, and picking
  Smooth, Glide, Dissolve and Magic Lamp changes the effects KWin reports as
  loaded.
* The repository checks used by Całestia: QML syntax, embedded bash, QML
  conventions (no new violations), config references, `qsTr` strings and the
  generated settings index.
* 52-language dictionaries are not part of this integration; only the Russian
  catalog is shipped. The page's other strings continue to come from the
  shell's own catalogs.

## Repository layout

```
files/                        ready-to-copy files, mirroring the shell tree
patch/window-animations-2.8.0.patch   git patch against v2.8.0
install.sh                    copy installer with backups and --uninstall
docs/screenshots/ru/          screenshots
```

## License

MIT, see [LICENSE](LICENSE).
