import QtQuick

Item {
    id: dot
    property var pageRef
    property color color: "#cba6f7"
    property real cx: 0
    property real cy: 0
    property bool pulse: false
    property real breath: 0
    SequentialAnimation on breath {
        running: dot.pulse && (dot.pageRef ? dot.pageRef.visible : false)
        loops: Animation.Infinite
        NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0; duration: 500; easing.type: Easing.InOutSine }
    }
    x: cx; y: cy
    Rectangle { readonly property real s: 16 + 6 * dot.breath; x: -s / 2; y: -s / 2; width: s; height: s; radius: s / 2; color: Qt.alpha(dot.color, 0.25) }
    Rectangle { x: -4; y: -4; width: 8; height: 8; radius: 4; color: dot.color }
}
