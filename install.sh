#!/usr/bin/env bash
# One-step installer for DMS HyprExpo Overview plugin
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ID="hyprexpoOverview"
DMS_PLUGINS_DIR="${HOME}/.config/dms/plugins"
TARGET_LINK="${DMS_PLUGINS_DIR}/${PLUGIN_ID}"

mkdir -p "$DMS_PLUGINS_DIR"

if [[ -L "$TARGET_LINK" || -d "$TARGET_LINK" ]]; then
    if [[ "$(readlink -f "$TARGET_LINK")" != "$(readlink -f "$SCRIPT_DIR")" ]]; then
        printf 'Replacing existing plugin path at %s\n' "$TARGET_LINK"
        rm -rf "$TARGET_LINK"
        ln -s "$SCRIPT_DIR" "$TARGET_LINK"
    fi
else
    ln -s "$SCRIPT_DIR" "$TARGET_LINK"
fi

printf 'Linked plugin: %s -> %s\n' "$TARGET_LINK" "$SCRIPT_DIR"

if [[ ! -f "${HOME}/.local/lib/hyprland/hyprexpo.so" ]]; then
    "${SCRIPT_DIR}/scripts/build-hyprexpo.sh"
else
    printf 'Found existing ~/.local/lib/hyprland/hyprexpo.so (skipping build; use Settings -> Build / Rebuild to recompile)\n'
fi

"${SCRIPT_DIR}/scripts/sync-hypr-config.sh"

if command -v dms >/dev/null 2>&1; then
    dms ipc call plugin-scan rescan >/dev/null 2>&1 || true
    dms ipc call plugins enable "$PLUGIN_ID" >/dev/null 2>&1 || true
fi

printf 'Done! Open DMS Settings -> Plugins -> HyprExpo Overview (or tap Super/Cmd) to use.\n'
