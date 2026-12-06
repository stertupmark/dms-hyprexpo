import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    readonly property string pluginDir: Qt.resolvedUrl(".").toString().replace(/^file:\/\//, "").replace(/\/$/, "")

    readonly property int columns: parseInt(pluginData.columns) || 3
    readonly property int gapsIn: pluginData.gapsIn !== undefined ? parseInt(pluginData.gapsIn) : 8
    readonly property int gapsOut: pluginData.gapsOut !== undefined ? parseInt(pluginData.gapsOut) : 12
    readonly property string bgColor: pluginData.bgColor ? String(pluginData.bgColor) : "#111111"
    readonly property string workspaceMethod: pluginData.workspaceMethod || "center current"
    readonly property bool bindSuperTap: pluginData.bindSuperTap === undefined ? true : pluginData.bindSuperTap === true
    readonly property bool replaceDmsOverview: pluginData.replaceDmsOverview === undefined ? true : pluginData.replaceDmsOverview === true

    property bool isLoaded: false
    property string loadedVersion: ""
    property bool settingsInitialized: false

    readonly property string settingsSignature: [
        columns,
        gapsIn,
        gapsOut,
        bgColor,
        workspaceMethod,
        bindSuperTap ? "true" : "false",
        replaceDmsOverview ? "true" : "false"
    ].join("|")

    onSettingsSignatureChanged: {
        if (!settingsInitialized)
            return;
        syncTimer.restart();
    }

    Component.onCompleted: {
        refreshStatus();
        initTimer.start();
    }

    Timer {
        id: initTimer
        interval: 600
        repeat: false
        onTriggered: root.settingsInitialized = true
    }

    Timer {
        id: syncTimer
        interval: 350
        repeat: false
        onTriggered: root.syncConfig()
    }

    function refreshStatus() {
        if (!statusProcess.running)
            statusProcess.running = true;
    }

    function toggleOverview() {
        if (!isLoaded) {
            refreshStatus();
        }
        toggleProcess.running = false;
        toggleProcess.running = true;
    }

    function syncConfig() {
        if (syncProcess.running)
            return;
        syncProcess.command = [
            "bash",
            pluginDir + "/scripts/sync-hypr-config.sh",
            String(columns),
            String(gapsIn),
            String(gapsOut),
            bgColor,
            workspaceMethod,
            bindSuperTap ? "true" : "false",
            replaceDmsOverview ? "true" : "false"
        ];
        syncProcess.running = true;
    }

    function rebuildPlugin() {
        if (buildProcess.running)
            return;
        buildProcess.command = ["bash", pluginDir + "/scripts/build-hyprexpo.sh"];
        buildProcess.running = true;
    }

    Process {
        id: statusProcess
        command: ["hyprctl", "plugin", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text || "";
                const loaded = out.indexOf("Plugin hyprexpo") !== -1;
                root.isLoaded = loaded;
                if (loaded) {
                    const match = out.match(/Plugin hyprexpo[\s\S]*?Version:\s*([^\n]+)/);
                    root.loadedVersion = match ? match[1].trim() : "loaded";
                } else {
                    root.loadedVersion = "";
                }
            }
        }
    }

    Process {
        id: toggleProcess
        command: ["hyprctl", "dispatch", "hyprexpo:expo", "toggle"]
    }

    Process {
        id: syncProcess
        onExited: (exitCode) => {
            if (exitCode === 0) {
                root.refreshStatus();
            }
        }
    }

    Process {
        id: buildProcess
        onExited: (exitCode) => {
            root.refreshStatus();
            if (exitCode === 0) {
                root.syncConfig();
            }
        }
    }

    IpcHandler {
        target: "hyprexpo"

        function toggle(): string {
            root.toggleOverview();
            return "HYPREXPO_TOGGLE_OK";
        }

        function status(): string {
            root.refreshStatus();
            return root.isLoaded ? ("loaded:" + root.loadedVersion) : "not_loaded";
        }

        function rebuild(): string {
            root.rebuildPlugin();
            return "HYPREXPO_BUILD_STARTED";
        }
    }

    pillClickAction: function() {
        root.toggleOverview();
    }

    horizontalBarPill: Component {
        Item {
            implicitWidth: barIcon.width
            implicitHeight: barIcon.height
            anchors.verticalCenter: parent.verticalCenter

            DIcon {
                id: barIcon
                anchors.centerIn: parent
                name: "grid_view"
                size: root.iconSizeLarge - 4
                color: root.isLoaded ? Theme.widgetIconColor : Theme.surfaceVariantText
            }
        }
    }

    verticalBarPill: Component {
        Item {
            implicitWidth: vBarIcon.width
            implicitHeight: vBarIcon.height
            anchors.horizontalCenter: parent.horizontalCenter

            DIcon {
                id: vBarIcon
                anchors.centerIn: parent
                name: "grid_view"
                size: root.iconSizeLarge - 4
                color: root.isLoaded ? Theme.widgetIconColor : Theme.surfaceVariantText
            }
        }
    }
}
