import QtQuick
import "../../"
import "."

// The Control Center's Horizon look: a tall window of night on the screen edge, wider for its Control tab. What it shows
// and does is ControlCenter's (ctrl, actions).
Item {
    id: view
    property var ctrl
    property var closeSeq
    property var actions
    property string edge: "right"
    readonly property bool hovered: win.hovered
    readonly property bool shortcutListening: settings.listening
    readonly property bool control: ctrl.page === "control"

    MouseArea { anchors.fill: parent; onClicked: masterWindow.switchWidget("hidden", "") }

    NightWindow {
        id: win
        edge: view.edge
        x: edge === "right" ? parent.width - width : 0
        y: 18; height: parent.height - 36
        width: view.control ? 684 : 432
        Behavior on width { enabled: view.ctrl.visible; NumberAnimation { duration: 550; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } }
        seed: 7.9
        open: view.ctrl.introStar
        running: view.ctrl.visible

        NightTabs {
            anchors.right: parent.right; anchors.rightMargin: 28
            y: 16; width: 376
            ctrl: view.ctrl
        }

        HorizonOverview {
            anchors.right: parent.right; anchors.rightMargin: 28
            y: 74; width: 376; height: parent.height - 134
            ctrl: view.ctrl
            actions: view.actions
            opacity: view.control ? 0 : 1
            visible: opacity > 0
            enabled: !view.control
            Behavior on opacity { NumberAnimation { duration: 280 } }
        }

        NightSettings {
            id: settings
            anchors.right: parent.right; anchors.rightMargin: 28
            y: 74; width: 628; height: parent.height - 108
            ctrl: view.ctrl
            closeSeq: view.closeSeq
        }
    }
}
