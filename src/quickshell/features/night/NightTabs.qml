import QtQuick
import "../../"
import "."

// The Control Center's two tabs, and the pencil that opens Edit panel.
Item {
    id: head
    property var ctrl
    height: 44; z: 2
    Row {
        spacing: 24
        Repeater {
            model: [{ id: "overview", name: I18n.t("syspanel.pages.overview") }, { id: "control", name: I18n.t("syspanel.pages.control") }]
            Item {
                id: tab
                required property var modelData
                readonly property bool on: head.ctrl.page === modelData.id
                width: label.implicitWidth; height: 44
                NightText { id: label; anchors.verticalCenter: parent.verticalCenter; text: tab.modelData.name; font.pixelSize: 16; color: tab.on || tabArea.containsMouse ? Night.text : Night.sub; Behavior on color { ColorAnimation { duration: 250 } } }
                Rectangle {
                    y: 36; width: parent.width; height: 2; radius: 1
                    color: Night.accent
                    transform: Scale { xScale: tab.on ? 1 : 0; Behavior on xScale { NumberAnimation { duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } } }
                }
                MouseArea {
                    id: tabArea
                    anchors.fill: parent; anchors.leftMargin: -8; anchors.rightMargin: -8
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: if (!tab.on) { head.ctrl.page = tab.modelData.id; Sounds.playSfx("reusables/iconbutton/click.wav"); }
                }
            }
        }
    }
    NightButton {
        anchors.right: parent.right; anchors.rightMargin: -11
        width: 44; height: 44
        icon: "󰏫"
        rotation: hovered ? -12 : 0
        Behavior on rotation { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        onClicked: { Sounds.playSfx("reusables/clickbutton/click.wav"); head.ctrl.editLooks(); }
    }
}
