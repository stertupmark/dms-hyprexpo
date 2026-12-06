# HyprExpo Overview (`hyprexpoOverview`) for Dux Shell (DMS)

A user-installable [Dux Modular Shell (DMS)](https://github.com/AvengeMedia/DankMaterialShell) plugin that brings a GNOME Activities / macOS Mission Control-style live workspace & window overview to **Hyprland 0.55+** (powered by [`sandwichfarm/hyprexpo`](https://github.com/sandwichfarm/hyprexpo)).

![HyprExpo Overview 3x3 Grid](docs/screenshot.jpg)

## Features

- **Live GPU-accelerated workspace & window grid** with drag-and-drop window previews and keyboard navigation.
- **GNOME-style single-tap `Super`/`Cmd` keybind** (plus optional `Super + Tab` / `Super + O` overrides).
- **DankBar widget button** (horizontal & vertical bar support) to toggle the overview with a click.
- **Native DMS Settings UI** to configure columns, gaps, workspace placement, backdrop color, and keybinds — plus one-click **Build / Rebuild Plugin** and **Reload Hyprland** buttons.
- **ABI-safe auto-builder (`scripts/build-hyprexpo.sh`)** that detects your exact running Hyprland commit (`hyprpm.toml` pin) and linked Lua ABI (`liblua5.4` on Ubuntu/Debian PPAs vs `liblua5.5` on Arch/Fedora).
- **DMS-safe Hyprland integration** — writes only `~/.config/hypr/hyprexpo_config.lua` and appends `require("hyprexpo_config")` to `~/.config/hypr/hyprland.lua` without modifying any DMS-managed files.

## Prerequisites

- **Dux Shell (DMS)** `>= 2.0.0`
- **Hyprland** `>= 0.55` (Lua configuration)
- Hyprland development headers & C++ build tools:
  - **Ubuntu / Debian (PPA):**
    ```bash
    sudo apt update && sudo apt install -y hyprland-plugin-deps cpio make g++ pkg-config git
    ```
  - **Arch Linux:**
    ```bash
    sudo pacman -S --needed base-devel cmake meson cpio pkgconf git hyprland
    ```
  - **Fedora:**
    ```bash
    sudo dnf install -y gcc-c++ make cmake meson cpio pkgconf-pkg-config git hyprland-devel
    ```

## Install

```bash
git clone https://github.com/stertupmark/dms-hyprexpo.git
cd dms-hyprexpo
./install.sh
```

Then restart DMS if the plugin doesn't appear immediately:

```bash
systemctl --user restart dms.service
```

## IPC Commands

```bash
dms ipc call hyprexpo toggle   # Toggle HyprExpo overview
dms ipc call hyprexpo status   # Check loaded plugin & version
dms ipc call hyprexpo rebuild  # Rebuild hyprexpo.so after a Hyprland upgrade
```

## After a Hyprland Upgrade

Hyprland plugins must match the exact compositor ABI. After upgrading Hyprland, either:
- Open **DMS Settings → Plugins → HyprExpo Overview → Build / Rebuild Plugin**, or
- Run `dms ipc call hyprexpo rebuild` (or `./scripts/build-hyprexpo.sh`).

## Uninstall

```bash
dms ipc call plugins disable hyprexpoOverview
rm -rf ~/.config/dms/plugins/hyprexpoOverview ~/.config/hypr/hyprexpo_config.lua ~/.local/lib/hyprland/hyprexpo.so
# Remove the `require("hyprexpo_config")` line from ~/.config/hypr/hyprland.lua
hyprctl reload
```
