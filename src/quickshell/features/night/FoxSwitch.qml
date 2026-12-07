import QtQuick
import "../../"
import "."

// A switch of the Fox Control Center: a star of the fox, brighter when it is on, its words beside it.
Item {
    id: root
    property var desk                    // NightSwitches
    required property int index
    property string side: "r"            // where the words go: r, l, t (above), b (below)
    readonly property bool on: desk.on(index)
    readonly property string note: desk.note(index)
    width: 48; height: 48

    NightStar {
        anchors.centerIn: parent
        size: 26
        lit: root.on
        opacity: root.on || area.containsMouse ? 1 : 0.75
        scale: area.pressed ? 0.7 : root.on ? 1.35 : area.containsMouse ? 0.85 : 0.55
        rotation: root.on ? 90 : 0
        Behavior on scale { NumberAnimation { duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
        Behavior on rotation { NumberAnimation { duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
        Behavior on opacity { NumberAnimation { duration: 300 } }
    }
    Column {
        id: words
        readonly property color ink: root.on || area.containsMouse ? Night.text : Night.sub
        x: root.side === "r" || root.side === "b" ? 50 : root.side === "l" ? -2 - width : (48 - width) / 2
        y: root.side === "t" ? -height : root.side === "b" ? 18 : (48 - height) / 2
        NightText { anchors.right: root.side === "l" ? parent.right : undefined; anchors.horizontalCenter: root.side === "t" ? parent.horizontalCenter : undefined
                    text: root.desk.names[root.index]; weight: Font.Medium; color: words.ink; Behavior on color { ColorAnimation { duration: 300 } } }
        NightText { anchors.right: root.side === "l" ? parent.right : undefined; anchors.horizontalCenter: root.side === "t" ? parent.horizontalCenter : undefined
                    visible: text !== ""; width: Math.min(implicitWidth, 130); text: root.note; font.pixelSize: 13; color: words.ink; Behavior on color { ColorAnimation { duration: 300 } } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: (e) => { if (e.button === Qt.RightButton) root.desk.more(root.index); else root.desk.press(root.index); }
    }
}
