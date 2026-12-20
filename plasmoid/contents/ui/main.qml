import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    property string active: "unknown"   // GPU driving the screen: intel | discrete
    property string dgpu: "unknown"     // discrete GPU power: on | off
    property string dgpuVendor: "Discrete"
    property string next: "unknown"     // GPU chosen for next boot
    property string busy: ""
    property string error: ""

    readonly property bool onIntel: active === "intel"
    readonly property bool rebootPending: next !== "unknown" && active !== "unknown" && next !== active
    readonly property string statusCmd: "@BINDIR@/gpu-mode-status"
    readonly property string helper: "pkexec @LIBEXECDIR@/gpu-mode-helper "
    readonly property string rebootCmd: "gdbus call --session --dest org.kde.LogoutPrompt --object-path /LogoutPrompt --method org.kde.LogoutPrompt.promptReboot"

    function gpuName(g) {
        return g === "intel" ? "Intel (integrated)" : g === "discrete" ? dgpuVendor + " (discrete)" : "Unknown";
    }

    Plasmoid.icon: onIntel ? "battery-profile-powersave-symbolic" : "battery-profile-performance-symbolic"
    Plasmoid.status: PlasmaCore.Types.ActiveStatus
    toolTipMainText: "GPU: " + gpuName(active)
    toolTipSubText: (onIntel ? dgpuVendor + " card " + (dgpu === "off" ? "powered off" : "powered on") : "Performance mode")
                    + (rebootPending ? "\nNext boot: " + gpuName(next) : "")

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            if (source === root.statusCmd) {
                root.parseStatus(data["stdout"] || "");
                return;
            }
            if (source === root.rebootCmd)
                return;
            root.busy = "";
            const code = data["exit code"];
            if (code === 126 || code === 127)
                root.error = "Cancelled.";
            else if (code !== 0)
                root.error = (data["stderr"] || "").trim() || ("Failed (exit code " + code + ").");
            else
                root.error = "";
            root.refresh();
        }
    }

    function refresh() { exec.connectSource(statusCmd); }

    function parseStatus(out) {
        for (const line of out.split("\n")) {
            const i = line.indexOf("=");
            if (i < 0) continue;
            const k = line.slice(0, i), v = line.slice(i + 1).trim();
            if (k === "active") active = v;
            else if (k === "dgpu") dgpu = v;
            else if (k === "next") next = v;
            else if (k === "dgpu_vendor") dgpuVendor = v;
        }
    }

    function run(action, message) {
        busy = message;
        error = "";
        exec.connectSource(helper + action);
    }

    Timer {
        interval: root.expanded ? 2000 : 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    fullRepresentation: PlasmaExtras.Representation {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 20
        Layout.preferredWidth: Kirigami.Units.gridUnit * 20
        Layout.preferredHeight: content.implicitHeight + header.implicitHeight + Kirigami.Units.largeSpacing * 2

        header: PlasmaExtras.PlasmoidHeading {
            PlasmaExtras.Heading {
                level: 1
                text: "Graphics"
            }
        }

        ColumnLayout {
            id: content
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing
            spacing: Kirigami.Units.smallSpacing

            GridLayout {
                columns: 2
                columnSpacing: Kirigami.Units.largeSpacing
                Layout.fillWidth: true

                PC3.Label { text: "Screen:"; opacity: 0.7 }
                PC3.Label { text: root.gpuName(root.active); font.bold: true; Layout.fillWidth: true }

                PC3.Label { text: root.dgpuVendor + " card:"; opacity: 0.7 }
                PC3.Label {
                    Layout.fillWidth: true
                    text: !root.onIntel ? "In use (drives the screen)"
                        : root.dgpu === "off" ? "Powered off" : "Powered on (idle)"
                }

                PC3.Label { text: "Next boot:"; opacity: 0.7 }
                PC3.Label { text: root.gpuName(root.next); Layout.fillWidth: true }
            }

            Kirigami.Separator { Layout.fillWidth: true; Layout.topMargin: Kirigami.Units.smallSpacing }

            PlasmaExtras.Heading { level: 4; text: "GPU after reboot" }

            PC3.RadioButton {
                text: "Intel: longer battery, cooler"
                checked: root.next === "intel"
                enabled: root.busy === ""
                onClicked: if (root.next !== "intel") root.run("next-intel", "Selecting Intel for next boot…")
            }
            PC3.RadioButton {
                text: root.dgpuVendor + ": faster 3D, uses more power"
                checked: root.next === "discrete"
                enabled: root.busy === ""
                onClicked: if (root.next !== "discrete") root.run("next-discrete", "Selecting " + root.dgpuVendor + " for next boot…")
            }

            RowLayout {
                visible: root.rebootPending
                Layout.fillWidth: true
                PC3.Label {
                    text: "Restart to switch."
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }
                PC3.Button {
                    icon.name: "system-reboot"
                    text: "Restart…"
                    onClicked: exec.connectSource(root.rebootCmd)
                }
            }

            PC3.Label {
                visible: root.onIntel
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.7
                text: "The " + root.dgpuVendor + " card stays off while on Intel. It can't be turned back on without restarting."
            }

            RowLayout {
                visible: root.busy !== ""
                PC3.BusyIndicator { implicitWidth: Kirigami.Units.iconSizes.small; implicitHeight: implicitWidth; running: visible }
                PC3.Label { text: root.busy }
            }

            PC3.Label {
                visible: root.error !== ""
                text: root.error
                color: Kirigami.Theme.negativeTextColor
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Item { Layout.fillHeight: true }
        }
    }
}
