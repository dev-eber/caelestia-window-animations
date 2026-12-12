#!/usr/bin/env bash
# Install the Window Animations integration into a Całestia shell tree.
#
#   ./install.sh [SHELL_DIR] [--restart] [--no-translations] [--force]
#   ./install.sh --uninstall [SHELL_DIR]
#
# SHELL_DIR defaults to ~/.config/quickshell/caelestia. Every file the script
# replaces is copied to a timestamped backup first; --uninstall restores the
# latest one.

set -euo pipefail

BASE_VERSION="v2.8.0"
BASE_COMMIT="f2c96d603adc"
BASE_QM_SHA="ea50d629755bd6b2a86b3e7c7a50fb14ce40265f109be0f4327b0a722e3520fe"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/caelestia-window-animations"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SHELL_DIR=""
DO_RESTART=0
DO_TRANSLATIONS=1
FORCE=0
UNINSTALL=0

usage() {
    cat <<'EOF'
Usage: ./install.sh [SHELL_DIR] [--restart] [--no-translations] [--force]
       ./install.sh --uninstall [SHELL_DIR]

SHELL_DIR defaults to ~/.config/quickshell/caelestia.
EOF
}

fail() {
    echo "[ERR] $*" >&2
    exit 1
}

warn() {
    echo "[WARN] $*" >&2
}

info() {
    echo "[INFO] $*"
}

for arg in "$@"; do
    case "$arg" in
        --restart) DO_RESTART=1 ;;
        --no-translations) DO_TRANSLATIONS=0 ;;
        --force) FORCE=1 ;;
        --uninstall) UNINSTALL=1 ;;
        -h|--help) usage; exit 0 ;;
        -*) fail "unknown option: $arg" ;;
        *)
            [[ -z "$SHELL_DIR" ]] || fail "only one SHELL_DIR may be given"
            SHELL_DIR="$arg"
            ;;
    esac
done

SHELL_DIR="${SHELL_DIR:-$HOME/.config/quickshell/caelestia}"

if ((UNINSTALL)); then
    [[ -d "$STATE_DIR" ]] || fail "no backups found in $STATE_DIR"
    backup="$(find "$STATE_DIR" -maxdepth 1 -type d -name 'backup-*' | sort | tail -n 1)"
    [[ -n "$backup" ]] || fail "no backups found in $STATE_DIR"
    [[ -f "$backup/existing" ]] || fail "backup manifest missing in $backup"

    info "restoring $backup"
    while IFS= read -r rel; do
        [[ -n "$rel" ]] || continue
        mkdir -p "$SHELL_DIR/$(dirname "$rel")"
        cp -p "$backup/$rel" "$SHELL_DIR/$rel"
        info "restored $rel"
    done < "$backup/existing"
    while IFS= read -r rel; do
        [[ -n "$rel" ]] || continue
        rm -f "$SHELL_DIR/$rel"
        info "removed $rel"
    done < "$backup/absent"

    info "restart the shell to load the previous page:"
    echo "    systemctl --user restart caelestia-shell.service"
    exit 0
fi

[[ -f "$SHELL_DIR/shell.qml" ]] || fail "not a Całestia shell tree: $SHELL_DIR"
[[ -d "$SHELL_DIR/modules/nexus/pages/desktop" ]] || fail "missing modules/nexus/pages/desktop in $SHELL_DIR"

version=""
[[ -f "$SHELL_DIR/.current_version" ]] && version="$(sed -n 's/^VERSION=//p' "$SHELL_DIR/.current_version" | head -n 1)"

if [[ -n "$version" && "$version" != "$BASE_VERSION" ]]; then
    if [[ "${version%.*}" != "${BASE_VERSION%.*}" ]]; then
        ((FORCE)) || fail "this patch targets Całestia $BASE_VERSION, found $version; rerun with --force to install anyway"
        warn "installing on $version, which is not the $BASE_VERSION series"
    else
        warn "Całestia $version found; the patch was made against $BASE_VERSION and should still apply"
    fi
fi

stamp="$(date +%Y%m%d-%H%M%S)"
BACKUP="$STATE_DIR/backup-$stamp"
mkdir -p "$BACKUP"
: > "$BACKUP/existing"
: > "$BACKUP/absent"

backup_one() {
    local rel="$1"
    if [[ -f "$SHELL_DIR/$rel" ]]; then
        mkdir -p "$BACKUP/$(dirname "$rel")"
        cp -p "$SHELL_DIR/$rel" "$BACKUP/$rel"
        echo "$rel" >> "$BACKUP/existing"
    else
        echo "$rel" >> "$BACKUP/absent"
    fi
}

for rel in \
    modules/nexus/pages/desktop/KrohnkitePage.qml \
    modules/nexus/pages/desktop/WindowAnimationPreview.qml \
    modules/nexus/pages/desktop/WindowAnimationSets.js \
    modules/nexus/PageRowIndex.qml \
    translations/caelestia_ru.qm; do
    backup_one "$rel"
done

info "backup: $BACKUP"

for rel in \
    modules/nexus/pages/desktop/KrohnkitePage.qml \
    modules/nexus/pages/desktop/WindowAnimationPreview.qml \
    modules/nexus/pages/desktop/WindowAnimationSets.js; do
    cp "$ROOT/files/$rel" "$SHELL_DIR/$rel"
    info "installed $rel"
done

# The page row is what makes the new row searchable. It is inserted instead of
# replacing the generated file, so a shell that regenerated its index keeps the
# rest of its rows.
if ! command -v python3 >/dev/null 2>&1; then
    warn "python3 not found; the Animation Set row will not be searchable"
else
python3 - "$SHELL_DIR/modules/nexus/PageRowIndex.qml" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])
if not path.is_file():
    print("[WARN] PageRowIndex.qml not found; the row stays out of search")
    sys.exit(0)

text = path.read_text(encoding="utf-8")
if 'label: qsTr("Animation Set")' in text:
    print("[INFO] search index already has the Animation Set row")
    sys.exit(0)

block = """        {
            label: qsTr("Animation Set"),
            description: qsTr("Opening, minimizing and closing in a single preset"),
            section: qsTr("Window Tiling"),
            pageIdx: 1,
            subPage: "krohnkite"
        },
"""

lines = text.splitlines(keepends=True)
anchor = None
for index, line in enumerate(lines):
    if 'label: qsTr("Gap Between Windows")' not in line:
        continue
    for back in range(index, -1, -1):
        if lines[back].rstrip("\n") == "        {":
            anchor = back
            break
    break

if anchor is None:
    print("[WARN] could not find the Window Tiling rows in PageRowIndex.qml; the row stays out of search")
    sys.exit(0)

lines.insert(anchor, block)
path.write_text("".join(lines), encoding="utf-8")
print("[INFO] added the Animation Set row to PageRowIndex.qml")
PY
fi

if ((DO_TRANSLATIONS)); then
    target_qm="$SHELL_DIR/translations/caelestia_ru.qm"
    target_sha="$(sha256sum "$target_qm" 2>/dev/null | cut -d' ' -f1)"
    if [[ "$target_sha" == "$BASE_QM_SHA" ]]; then
        cp "$ROOT/files/translations/caelestia_ru.qm" "$target_qm"
        info "installed the Russian catalog"
    elif ((FORCE)); then
        cp "$ROOT/files/translations/caelestia_ru.qm" "$target_qm"
        warn "replaced a Russian catalog that does not match $BASE_VERSION because --force was given"
    else
        warn "the Russian catalog is not the $BASE_VERSION one; kept it and left the new strings in English"
        warn "rerun with --force to replace it anyway, or with --no-translations to silence this"
    fi
else
    info "translations left alone (--no-translations)"
fi

info "done; restart the shell to load the page:"
echo "    systemctl --user restart caelestia-shell.service"
echo "    qs -p \"$SHELL_DIR/shell.qml\" ipc call nexus openPage desktop krohnkite"

if ((DO_RESTART)); then
    if systemctl --user restart caelestia-shell.service; then
        info "shell restarted"
    else
        warn "could not restart the shell; run the command above"
    fi
fi
