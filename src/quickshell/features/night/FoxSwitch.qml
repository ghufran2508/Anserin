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
    signal litUp(int idx)
    width: 48; height: 48
    property bool ready: false
    Component.onCompleted: Qt.callLater(() => root.ready = true)
    onOnChanged: {
        if (!ready || !visible) return;
        swell.play(on);
        if (on) {
            Night.burst(starWrap, 24, 24, 9, 130, 7);
            Night.ring(starWrap, 24, 24, 42, 14);
            litUp(index);
        } else {
            Night.gather(starWrap, 24, 24, 8, 30);
        }
    }
    function pulse() {
        Night.burst(starWrap, 24, 24, 5, 80, 6);
        wavePop.restart();
    }

    Item {
        id: starWrap
        anchors.fill: parent
        NightStar {
            id: star
            anchors.centerIn: parent
            size: 26
            lit: root.on
            opacity: root.on || area.containsMouse ? 1 : 0.75
            scale: area.pressed ? 0.7 : root.on ? 1.35 : area.containsMouse ? 0.85 : 0.55
            Behavior on scale { NumberAnimation { duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
            Behavior on opacity { NumberAnimation { duration: 300 } }
        }
    }
    NightSwell { id: swell; target: starWrap }
    SequentialAnimation {
        id: wavePop
        NumberAnimation { target: starWrap; property: "scale"; to: 1.7; duration: 160; easing.type: Easing.OutQuad }
        NumberAnimation { target: starWrap; property: "scale"; to: 1; duration: 260; easing.type: Easing.OutCubic }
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
