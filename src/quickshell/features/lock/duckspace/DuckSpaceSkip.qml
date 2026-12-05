import QtQuick
import "../../../"

// Duck space "Skip" pill (bottom right, where the power button appears later). Only a visual hint:
// DuckSpaceLock's full-screen MouseArea takes the click anywhere on the screen. Fades out once skipped.
Rectangle {
    id: root
    property bool shown: false

    readonly property bool hot: hov.hovered
    width: row.implicitWidth + Scaler.s(36)
    height: Scaler.s(44)
    radius: height / 2
    visible: opacity > 0
    opacity: shown ? 1 : 0
    scale: hot ? 1.06 : 1
    color: hot ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.35)
    border.width: Math.max(1, Scaler.s(1.5))
    border.color: Qt.rgba(1, 1, 1, 0.85)
    Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
    Behavior on color { ColorAnimation { duration: 180 } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Scaler.s(8)
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Skip"
            color: "#ffffff"
            font.family: ThemeBackend.fontFamily
            font.pixelSize: Scaler.s(16)
            font.weight: Font.Medium
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "󰒭"
            color: "#ffffff"
            font.pixelSize: Scaler.s(18)
        }
    }

    HoverHandler { id: hov }
}
