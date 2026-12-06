import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins
import qs.Modules.Settings.Widgets

PluginSettings {
    id: settingsRoot

    pluginId: "hyprexpoOverview"

    readonly property string pluginDir: Qt.resolvedUrl(".").toString().replace(/^file:\/\//, "").replace(/\/$/, "")
    property bool isLoaded: false
    property string loadedVersion: ""
    property bool isBuilding: false
    property string buildMessage: ""
    property bool buildError: false

    Component.onCompleted: checkStatus()

    function checkStatus() {
        if (!statusProc.running)
            statusProc.running = true;
    }

    function runBuild() {
        if (buildProc.running)
            return;
        isBuilding = true;
        buildError = false;
        buildMessage = "Building hyprexpo.so against your running Hyprland ABI...";
        buildProc.command = ["bash", pluginDir + "/scripts/build-hyprexpo.sh"];
        buildProc.running = true;
    }

    function runReload() {
        if (!reloadProc.running)
            reloadProc.running = true;
    }

    Process {
        id: statusProc
        command: ["hyprctl", "plugin", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text || "";
                const loaded = out.indexOf("Plugin hyprexpo") !== -1;
                settingsRoot.isLoaded = loaded;
                if (loaded) {
                    const match = out.match(/Plugin hyprexpo[\s\S]*?Version:\s*([^\n]+)/);
                    settingsRoot.loadedVersion = match ? match[1].trim() : "loaded";
                } else {
                    settingsRoot.loadedVersion = "";
                }
            }
        }
    }

    Process {
        id: buildProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    const lines = text.trim().split("\n");
                    settingsRoot.buildMessage = lines[lines.length - 1];
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0 && settingsRoot.buildError) {
                    const lines = text.trim().split("\n");
                    settingsRoot.buildMessage = lines[lines.length - 1];
                }
            }
        }
        onExited: (exitCode) => {
            settingsRoot.isBuilding = false;
            settingsRoot.buildError = exitCode !== 0;
            if (exitCode === 0) {
                settingsRoot.buildMessage = "Built and loaded hyprexpo.so successfully.";
            } else if (!settingsRoot.buildMessage) {
                settingsRoot.buildMessage = "Build failed (exit " + exitCode + "). Check Hyprland dev headers.";
            }
            settingsRoot.checkStatus();
        }
    }

    Process {
        id: reloadProc
        command: ["hyprctl", "reload"]
        onExited: settingsRoot.checkStatus()
    }

    SettingsCard {
        title: "HyprExpo Compositor Plugin"
        iconName: "grid_view"

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingM

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingS

                DIcon {
                    name: settingsRoot.isLoaded ? "check_circle" : "warning"
                    size: Theme.iconSize
                    color: settingsRoot.isLoaded ? Theme.primary : Theme.warning
                }

                StyledText {
                    Layout.fillWidth: true
                    text: settingsRoot.isLoaded
                        ? "Loaded (" + settingsRoot.loadedVersion + ")"
                        : "Not loaded — click Build / Rebuild to compile hyprexpo.so for your Hyprland version"
                    color: Theme.surfaceText
                    wrapMode: Text.WordWrap
                }
            }

            StyledText {
                visible: settingsRoot.buildMessage.length > 0
                Layout.fillWidth: true
                text: settingsRoot.buildMessage
                font.pixelSize: Theme.fontSizeSmall
                color: settingsRoot.buildError ? Theme.error : Theme.surfaceVariantText
                wrapMode: Text.WordWrap
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingS

                DButton {
                    text: settingsRoot.isBuilding ? "Building..." : "Build / Rebuild Plugin"
                    iconName: "build"
                    busy: settingsRoot.isBuilding
                    enabled: !settingsRoot.isBuilding
                    onClicked: settingsRoot.runBuild()
                }

                DButton {
                    text: "Reload Hyprland"
                    iconName: "refresh"
                    variant: "outlined"
                    enabled: !settingsRoot.isBuilding
                    onClicked: settingsRoot.runReload()
                }
            }
        }
    }

    SettingsCard {
        title: "Overview Grid"
        iconName: "dashboard"

        SliderSetting {
            settingKey: "columns"
            label: "Grid columns"
            description: "Number of workspace columns shown in the overview grid"
            minimum: 2
            maximum: 5
            defaultValue: 3
        }

        SliderSetting {
            settingKey: "gapsIn"
            label: "Inner gap"
            description: "Spacing in pixels between workspace previews"
            minimum: 0
            maximum: 24
            defaultValue: 8
            unit: "px"
        }

        SliderSetting {
            settingKey: "gapsOut"
            label: "Outer gap"
            description: "Margin in pixels around the overview grid"
            minimum: 0
            maximum: 32
            defaultValue: 12
            unit: "px"
        }

        SelectionSetting {
            settingKey: "workspaceMethod"
            label: "Workspace placement"
            description: "How workspaces are arranged in the grid"
            options: [
                { label: "Center current workspace", value: "center current" },
                { label: "Start from workspace 1", value: "first 1" }
            ]
            defaultValue: "center current"
        }

        ColorSetting {
            settingKey: "bgColor"
            label: "Backdrop color"
            description: "Background color behind workspace previews"
            defaultValue: "#111111"
        }
    }

    SettingsCard {
        title: "Keybinds"
        iconName: "keyboard"

        ToggleSetting {
            settingKey: "bindSuperTap"
            label: "Single-tap Super / Cmd key"
            description: "Tapping Super alone toggles the HyprExpo overview (GNOME Activities style)"
            defaultValue: true
        }

        ToggleSetting {
            settingKey: "replaceDmsOverview"
            label: "Replace Super + Tab and Super + O"
            description: "Use HyprExpo instead of DMS's built-in overview on Super + Tab and Super + O"
            defaultValue: true
        }
    }
}
