import QtQuick
import "../../"

// Full-width tactile slider inside StyleEditorCard: left label, right tabular value pill, optional Reset/Auto pill.
Column {
    id: root
    property string label: ""
    property string valueText: ""
    property real from: 0
    property real to: 1
    property real stepSize: 0.05
    property real value: 0
    property string resetLabel: ""
    property bool resetActive: false
    signal moved(real value)
    signal resetClicked()

    function s(v) { return Scaler.s(v); }
    function pick(px) {
        const t = Math.max(0, Math.min(1, px / Math.max(1, track.width)));
        const raw = from + t * (to - from);
        const snapped = stepSize > 0 ? Math.round(raw / stepSize) * stepSize : raw;
        moved(Math.max(from, Math.min(to, snapped)));
    }

    width: parent ? parent.width : s(312)
    spacing: s(6)
    opacity: enabled ? 1 : 0.42

    Item {
        width: parent.width
        height: root.s(20)
        Text {
            anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
            text: root.label
            font.family: ThemeBackend.fontFamily
            font.pixelSize: Math.round(root.s(11.5))
            font.weight: Font.Medium
            color: Qt.alpha(ThemeBackend.text, 0.84)
        }
        Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: root.s(6)
            Rectangle {
                visible: root.resetLabel !== "" && !root.resetActive
                anchors.verticalCenter: parent.verticalCenter
                width: rLbl.implicitWidth + root.s(12); height: root.s(20); radius: height / 2
                color: rMa.containsMouse ? Qt.alpha(ThemeBackend.surface1, 0.78) : Qt.alpha(ThemeBackend.crust, 0.6)
                border.width: 1
                border.color: Qt.alpha(ThemeBackend.surface2, 0.35)
                Text {
                    id: rLbl; anchors.centerIn: parent
                    text: root.resetLabel
                    font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(root.s(10))
                    font.weight: Font.Medium
                    color: ThemeBackend.subtext0
                }
                MouseArea {
                    id: rMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { Sounds.playSfx("reusables/iconbutton/click.wav", 0.5); root.resetClicked(); }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.valueText
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Math.round(root.s(11.5))
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
                color: ThemeBackend.mauve
            }
        }
    }

    Item {
        id: track
        width: parent.width
        height: root.s(20)
        readonly property real frac: root.to > root.from ? Math.max(0, Math.min(1, (root.value - root.from) / (root.to - root.from))) : 0

        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: root.s(4); radius: height / 2
            color: Qt.alpha(ThemeBackend.text, 0.16)
            Rectangle {
                width: parent.width * track.frac
                height: parent.height; radius: parent.radius
                color: ThemeBackend.mauve
            }
        }
        Rectangle {
            width: drag.pressed ? root.s(15) : drag.containsMouse ? root.s(14) : root.s(12)
            height: width; radius: width / 2
            x: Math.max(0, Math.min(track.width - width, track.width * track.frac - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            color: ThemeBackend.text
            border.width: 2; border.color: ThemeBackend.mauve
            Behavior on width { NumberAnimation { duration: 120 } }
        }
        MouseArea {
            id: drag
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            onPressed: (e) => root.pick(e.x)
            onPositionChanged: (e) => { if (pressed) root.pick(e.x); }
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (e) => {
                const delta = (e.angleDelta.y > 0 ? 1 : -1) * Math.max(root.stepSize, (root.to - root.from) / 48);
                root.moved(Math.max(root.from, Math.min(root.to, root.value + delta)));
                e.accepted = true;
            }
        }
    }
}
