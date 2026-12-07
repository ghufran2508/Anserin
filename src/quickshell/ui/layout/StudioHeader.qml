import QtQuick
import "../expressive"
import "../../"

// The floating header pill the full-screen editors share (Edit module, Redactor, Lock screen): a morphing icon
// badge, a title with one short line under it, the editor's own buttons (default property) and Done.
// `shown` (0..1) drops it in from above; it is the only Done the editor has.
Rectangle {
    id: head
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property string doneText: I18n.t("widgets.redactor.done", "Done")
    property real shown: 1
    default property alias actions: extra.data
    signal done()

    function s(v) { return Scaler.s(v); }

    implicitWidth: row.implicitWidth + s(16)
    implicitHeight: s(52)
    radius: height / 2
    color: Qt.alpha(ThemeBackend.base, 0.96)
    border.width: 1
    border.color: Qt.alpha(ThemeBackend.surface2, 0.6)
    opacity: shown
    visible: opacity > 0.01
    transform: Translate { y: (1 - head.shown) * -head.s(28) }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        x: head.s(8)
        spacing: head.s(10)

        ExShape {
            anchors.verticalCenter: parent.verticalCenter
            width: head.s(36); height: width
            shape: badgeMa.containsMouse ? "cookie" : "circle"
            lobes: 9
            color: Qt.alpha(ThemeBackend.mauve, 0.2)
            Text {
                anchors.centerIn: parent
                text: head.icon
                font.family: ThemeBackend.iconFont
                font.pixelSize: Math.round(head.s(17))
                color: ThemeBackend.mauve
            }
            MouseArea { id: badgeMa; anchors.fill: parent; hoverEnabled: true }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            Text { text: head.title; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(head.s(14)); font.weight: Font.DemiBold; color: ThemeBackend.text }
            Text { visible: text !== ""; text: head.subtitle; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(head.s(11)); color: ThemeBackend.subtext0 }
        }

        Item { width: head.s(4); height: 1 }

        Row {
            id: extra
            anchors.verticalCenter: parent.verticalCenter
            spacing: head.s(6)
        }

        ExButton {
            anchors.verticalCenter: parent.verticalCenter
            variant: "filled"
            size: "s"
            icon: "󰄬"
            text: head.doneText
            onClicked: head.done()
        }
    }
}
