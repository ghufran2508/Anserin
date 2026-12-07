import QtQuick
import "../../"

// Grouped section box inside StyleEditorCard: subtle rounded surface with an easy-to-scan uppercase kicker.
Rectangle {
    id: grp
    property string title: ""
    property string badge: ""
    default property alias content: inner.data

    function s(v) { return Scaler.s(v); }

    width: parent ? parent.width : s(336)
    implicitHeight: inner.y + inner.implicitHeight + s(12)
    radius: s(16)
    color: Qt.alpha(ThemeBackend.surface0, 0.55)
    border.width: 1
    border.color: Qt.alpha(ThemeBackend.surface2, 0.32)

    Item {
        id: topRow
        visible: grp.title !== ""
        x: grp.s(12); y: grp.s(10)
        width: parent.width - grp.s(24)
        height: visible ? grp.s(16) : 0
        Text {
            anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
            text: grp.title.toUpperCase()
            font.family: ThemeBackend.fontFamily
            font.pixelSize: Math.round(grp.s(10))
            font.weight: Font.Bold
            font.letterSpacing: 0.9
            color: ThemeBackend.subtext0
        }
        Text {
            visible: grp.badge !== ""
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            text: grp.badge
            font.family: ThemeBackend.fontFamily
            font.pixelSize: Math.round(grp.s(10))
            font.weight: Font.Medium
            color: Qt.alpha(ThemeBackend.mauve, 0.9)
        }
    }

    Column {
        id: inner
        x: grp.s(12)
        y: grp.title !== "" ? (topRow.y + topRow.height + grp.s(9)) : grp.s(12)
        width: parent.width - grp.s(24)
        spacing: grp.s(10)
    }
}
