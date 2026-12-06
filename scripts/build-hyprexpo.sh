#!/usr/bin/env bash
# ABI-safe builder for sandwichfarm/hyprexpo on Hyprland 0.55+ (Arch, Fedora, Ubuntu/Debian)
set -euo pipefail

REPO_URL="${HYPREXPO_REPO_URL:-https://github.com/sandwichfarm/hyprexpo.git}"
INSTALL_DIR="${HOME}/.local/lib/hyprland"
INSTALL_PATH="${INSTALL_DIR}/hyprexpo.so"

die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

suggest_deps() {
    if command -v apt >/dev/null 2>&1; then
        printf 'Install build dependencies on Ubuntu/Debian:\n  sudo apt update && sudo apt install -y hyprland-plugin-deps cpio make g++ pkg-config git\n' >&2
    elif command -v pacman >/dev/null 2>&1; then
        printf 'Install build dependencies on Arch Linux:\n  sudo pacman -S --needed base-devel cmake meson cpio pkgconf git hyprland\n' >&2
    elif command -v dnf >/dev/null 2>&1; then
        printf 'Install build dependencies on Fedora:\n  sudo dnf install -y gcc-c++ make cmake meson cpio pkgconf-pkg-config git hyprland-devel\n' >&2
    fi
}

for cmd in git make g++ pkg-config hyprctl; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        suggest_deps
        die "Missing required command: $cmd"
    fi
done

if ! pkg-config --exists hyprland; then
    suggest_deps
    die "Hyprland development headers (hyprland.pc) not found via pkg-config."
fi

# Detect exact running Hyprland commit
HYPR_COMMIT=""
if command -v python3 >/dev/null 2>&1; then
    HYPR_COMMIT="$(hyprctl version -j 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("commit",""))' 2>/dev/null || true)"
else
    HYPR_COMMIT="$(hyprctl version 2>/dev/null | sed -n 's/.*at commit \([0-9a-f]\{7,\}\).*/\1/p' | head -n1 || true)"
fi

# Detect exact Lua ABI linked by the running Hyprland binary
HYPR_BIN="$(command -v Hyprland || true)"
LUA_PKG=""
if [[ -n "$HYPR_BIN" ]] && command -v ldd >/dev/null 2>&1; then
    if ldd "$HYPR_BIN" 2>/dev/null | grep -q 'liblua5\.4'; then
        for cand in lua5.4 lua-5.4 lua54 lua; do
            if pkg-config --exists "$cand"; then
                LUA_PKG="$cand"
                break
            fi
        done
    elif ldd "$HYPR_BIN" 2>/dev/null | grep -q 'liblua5\.5'; then
        for cand in lua5.5 lua-5.5 lua55 lua; do
            if pkg-config --exists "$cand"; then
                LUA_PKG="$cand"
                break
            fi
        done
    fi
fi

if [[ -z "$LUA_PKG" ]]; then
    for cand in lua5.5 lua-5.5 lua5.4 lua-5.4 lua; do
        if pkg-config --exists "$cand"; then
            LUA_PKG="$cand"
            break
        fi
    done
fi

[[ -n "$LUA_PKG" ]] || {
    suggest_deps
    die "No Lua 5.4/5.5 development package found via pkg-config."
}

TMP_DIR="$(mktemp -d -t dms-hyprexpo-XXXXXX)"
trap 'rm -rf "$TMP_DIR"' EXIT

printf 'Cloning %s...\n' "$REPO_URL"
git clone --depth 40 "$REPO_URL" "$TMP_DIR/hyprexpo" >/dev/null 2>&1
cd "$TMP_DIR/hyprexpo"

# Match pinned commit from hyprpm.toml for the running Hyprland commit if available
if [[ -n "$HYPR_COMMIT" && -f hyprpm.toml ]]; then
    PIN_COMMIT="$(grep -F "\"$HYPR_COMMIT\"" hyprpm.toml | sed -n 's/.*"\([0-9a-f]\{40\}\)"[^"]*"\([0-9a-f]\{40\}\)".*/\2/p' | head -n1 || true)"
    if [[ -n "$PIN_COMMIT" ]]; then
        printf 'Found pinned hyprexpo commit %s for Hyprland %s\n' "${PIN_COMMIT:0:7}" "${HYPR_COMMIT:0:7}"
        git fetch --depth 1 origin "$PIN_COMMIT" >/dev/null 2>&1 || true
        git checkout "$PIN_COMMIT" >/dev/null 2>&1 || true
    fi
fi

# Allow Lua 5.4 when Hyprland itself links against liblua5.4 (e.g. Ubuntu/Debian PPA)
if [[ "$LUA_PKG" == *5.4* || "$LUA_PKG" == *54* ]]; then
    sed -i 's/>= 5\.5/>= 5.4/g' Makefile
fi

printf 'Building hyprexpo.so with LUA_PKG_CONFIG=%s...\n' "$LUA_PKG"
make all LUA_PKG_CONFIG="$LUA_PKG"

mkdir -p "$INSTALL_DIR"
# Unload previous copy if loaded so replacing the .so is clean
hyprctl plugin unload "$INSTALL_PATH" >/dev/null 2>&1 || true
install -m 755 hyprexpo.so "$INSTALL_PATH"

printf 'Loading %s...\n' "$INSTALL_PATH"
hyprctl plugin load "$INSTALL_PATH"

printf 'SUCCESS: hyprexpo installed and loaded at %s\n' "$INSTALL_PATH"
