# HyprExpo Overview Plugin for Dux Shell (DMS) — Design Spec

**Date:** 2026-12-06
**Plugin ID:** `hyprexpoOverview`
**Repository:** `~/Development/Repositories/dms-hyprexpo`
**Target:** Dux Shell (`dms`) >= 2.0.0 on Hyprland 0.55+ (Lua config)

## Goal

Package `sandwichfarm/hyprexpo` into a reusable, user-installable Dux Shell plugin with:
1. A DankBar widget button to toggle the live workspace/window overview (`hyprctl dispatch hyprexpo:expo toggle`) and an IPC interface (`dms ipc call hyprexpo toggle|status|rebuild`).
2. A native DMS Settings UI (`HyprExpoSettings.qml`) for grid columns, gaps, workspace method, background color, and keybinds (single-tap `Super`/`Cmd`, `Super + Tab`, `Super + O`), plus one-click Build/Rebuild & Reload actions.
3. A distro-aware, ABI-safe builder (`scripts/build-hyprexpo.sh`) that detects the exact running Hyprland commit and linked Lua ABI (`liblua5.4` vs `liblua5.5`), compiles `hyprexpo.so` into `~/.local/lib/hyprland/hyprexpo.so`, and loads it.
4. A safe config generator (`scripts/sync-hypr-config.sh`) that writes `~/.config/hypr/hyprexpo_config.lua` and appends `require("hyprexpo_config")` to `~/.config/hypr/hyprland.lua` without touching DMS-managed files.
5. A one-line `install.sh` for end users.
