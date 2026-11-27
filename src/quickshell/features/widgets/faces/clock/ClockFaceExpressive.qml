import QtQuick
import QtQuick.Layouts
import "../../../../ui"
import "../../../../"

// Expressive Clock & Date Desktop Widget (variant "expressive" under "time")
Item {
    id: root
    anchors.fill: parent
    clip: true

    property real minWidth: 180
    property real minHeight: 92
    property real maxWidth: 680
    property real maxHeight: 340
    property real minAspect: 1.3
    property real maxAspect: 3.6
    property bool isRound: false

    readonly property bool isLight: ThemeBackend.isLightTheme
    readonly property int pad: Math.max(10, Math.round(Math.min(width, height) * 0.11))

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
            anchors.margins: root.pad
            spacing: 2

            Text {
                text: DateTime.time
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Math.max(18, Math.min(64, Math.round(root.height * 0.36)))
                font.weight: Font.Bold
                color: ThemeBackend.text
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                text: Qt.formatDate(DateTime.now, "dddd, d MMMM yyyy")
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Math.max(10, Math.min(18, Math.round(root.height * 0.105)))
                font.weight: Font.Medium
                color: ThemeBackend.mauve
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Item { Layout.fillHeight: true }
            Text {
                text: "Anserin" + ((Location.city && Location.city !== "Unknown") ? (" · " + Location.city) : "")
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Math.max(9, Math.min(13, Math.round(root.height * 0.085)))
                color: ThemeBackend.subtext1
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }
    }
}
