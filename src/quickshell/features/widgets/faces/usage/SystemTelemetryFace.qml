import QtQuick
import QtQuick.Layouts
import "../../../../ui"
import "../../../../"

// Combined Expressive System Telemetry Desktop Widget (type "telemetry" under "system")
Item {
    id: root
    anchors.fill: parent
    clip: true

    property real minWidth: 170
    property real minHeight: 92
    property real maxWidth: 520
    property real maxHeight: 280
    property real minAspect: 1.3
    property real maxAspect: 3.4
    property bool isRound: false

    property bool isSubscribed: false
    function updateSubscription() {
        if (root.visible && !root.isSubscribed) { SysData.subscribe(); root.isSubscribed = true; }
        else if (!root.visible && root.isSubscribed) { SysData.unsubscribe(); root.isSubscribed = false; }
    }
    onVisibleChanged: updateSubscription()
    Component.onCompleted: updateSubscription()
    Component.onDestruction: { if (root.isSubscribed) { SysData.unsubscribe(); root.isSubscribed = false; } }

    readonly property bool isLight: ThemeBackend.isLightTheme
    function readableTint(c) {
        if (!c) return "#81d3dd";
        const lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
        if (!isLight && lum < 0.34) return Qt.lighter(c, 1.55);
        if (isLight && lum > 0.68) return Qt.darker(c, 1.45);
        return c;
    }
    readonly property color ramAccent: readableTint(ThemeBackend.sapphire)
    property real cpuFrac: Math.max(0, Math.min(1, isNaN(SysData.cpu) ? 0 : SysData.cpu / 100.0))
    property real ramFrac: Math.max(0, Math.min(1, isNaN(SysData.ramPercent) ? 0 : SysData.ramPercent / 100.0))
    readonly property int tempC: isNaN(SysData.temp) ? 0 : Math.round(SysData.temp)
    Behavior on cpuFrac { enabled: root.visible; SpringAnimation { spring: 5.5; damping: 0.65 } }
    Behavior on ramFrac { enabled: root.visible; SpringAnimation { spring: 5.5; damping: 0.65 } }

    Rectangle {
        anchors.fill: parent
        radius: Math.min(26, Math.max(14, ThemeBackend.clampedBorderRadius + 6))
        color: glassBg.active ? "transparent" : Qt.rgba(ThemeBackend.surface0.r, ThemeBackend.surface0.g, ThemeBackend.surface0.b, root.isLight ? 0.90 : 0.84)
        border.width: 1
        border.color: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.52)
        clip: true

        WallpaperBlur {
            id: glassBg
            z: -1
            anchors.fill: parent
            radius: parent.radius
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.max(10, Math.round(root.height * 0.13))
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Text { text: "󰍛"; font.family: ThemeBackend.iconFont; font.pixelSize: Math.max(12, Math.round(root.height * 0.13)); color: ThemeBackend.mauve }
                Text { text: "System"; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.max(11, Math.round(root.height * 0.12)); font.weight: Font.Bold; color: ThemeBackend.text }
                Item { Layout.fillWidth: true }
                Text { text: root.tempC + "°C"; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.max(10, Math.round(root.height * 0.11)); font.weight: Font.Bold; color: ThemeBackend.mauve }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    Text { text: "CPU"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: ThemeBackend.subtext1; Layout.preferredWidth: 30 }
                    Rectangle {
                        Layout.fillWidth: true; height: 7; radius: 3.5
                        color: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.55)
                        Rectangle { width: Math.max(7, parent.width * root.cpuFrac); height: parent.height; radius: 3.5; color: ThemeBackend.mauve }
                    }
                    Text { text: Math.round(root.cpuFrac * 100) + "%"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: ThemeBackend.text; Layout.preferredWidth: 30; horizontalAlignment: Text.AlignRight }
                }

                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    Text { text: "RAM"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: ThemeBackend.subtext1; Layout.preferredWidth: 30 }
                    Rectangle {
                        Layout.fillWidth: true; height: 7; radius: 3.5
                        color: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.55)
                        Rectangle { width: Math.max(7, parent.width * root.ramFrac); height: parent.height; radius: 3.5; color: root.ramAccent }
                    }
                    Text { text: Math.round(root.ramFrac * 100) + "%"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: ThemeBackend.text; Layout.preferredWidth: 30; horizontalAlignment: Text.AlignRight }
                }
            }
        }
    }
}
