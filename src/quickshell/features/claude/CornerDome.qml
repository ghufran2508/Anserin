import QtQuick
import QtQuick.Shapes
import "StudioTheme.js" as Th

// The Agents panel folded into the bottom-left corner: a small dome joined to the screen frame by two concave
// fillets, with the open agent inside (Clawd waving, then idle or typing; Antigravity's mark), a glow while it
// works, and a click to unfold. All state lives in ClaudeExperience (`stage`).
Item {
    id: dome
    required property var stage
    readonly property alias domeItem: cornerDome
    readonly property alias clawd: cornerClawd
    readonly property bool hovered: domeHover.hovered

    // Concave fillet joins around the bottom-left folded dome
    Shape {
        id: frameJoins
        anchors.fill: parent
        visible: dome.stage.domeP > 0.35
        opacity: Math.max(0, Math.min(1, (dome.stage.domeP - 0.35) / 0.55)) * (1 - dome.stage.exitP)
        preferredRendererType: Shape.CurveRenderer

        readonly property real joinR: 8
        readonly property real bx: cornerDome.x
        readonly property real by: cornerDome.y
        readonly property real bw: cornerDome.width
        readonly property real bh: cornerDome.height

        ShapePath {
            strokeColor: "transparent"
            fillColor: Th.c(dome.stage.agent, "#141110")
            startX: frameJoins.bx; startY: frameJoins.by - frameJoins.joinR
            PathLine { x: frameJoins.bx; y: frameJoins.by + 1 }
            PathLine { x: frameJoins.bx + frameJoins.joinR; y: frameJoins.by + 1 }
            PathArc {
                x: frameJoins.bx; y: frameJoins.by - frameJoins.joinR
                radiusX: frameJoins.joinR; radiusY: frameJoins.joinR
                direction: PathArc.Clockwise
            }
        }
        ShapePath {
            strokeColor: "transparent"
            fillColor: Th.c(dome.stage.agent, "#141110")
            startX: frameJoins.bx + frameJoins.bw + frameJoins.joinR; startY: frameJoins.by + frameJoins.bh
            PathLine { x: frameJoins.bx + frameJoins.bw - 1; y: frameJoins.by + frameJoins.bh }
            PathLine { x: frameJoins.bx + frameJoins.bw - 1; y: frameJoins.by + frameJoins.bh - frameJoins.joinR }
            PathArc {
                x: frameJoins.bx + frameJoins.bw + frameJoins.joinR; y: frameJoins.by + frameJoins.bh
                radiusX: frameJoins.joinR; radiusY: frameJoins.joinR
                direction: PathArc.Counterclockwise
            }
        }
    }

    // STAGE 3: FOLDED CORNER DOME (pops out when fold streak lands, shows Clawd waving -> Idle / Typing)
    Item {
        id: cornerDome
        visible: dome.stage.domeP > 0.01
        opacity: Math.min(1, dome.stage.domeP * 1.35) * (1 - dome.stage.exitP)
        x: dome.stage.domeTargetX
        y: dome.stage.domeTargetY
        width: dome.stage.domeW
        height: dome.stage.domeH
        transform: Scale {
            origin.x: 0
            origin.y: cornerDome.height
            xScale: Math.max(0.05, dome.stage.domeP)
            yScale: Math.max(0.05, dome.stage.domeP)
        }

        HoverHandler { id: domeHover }

        Rectangle {
            anchors.fill: parent
            topRightRadius: Math.min(width, height) * 0.72
            topLeftRadius: 0
            bottomLeftRadius: 0
            bottomRightRadius: 0
            color: Th.c(dome.stage.agent, "#141110")
            border.width: 1
            border.color: Th.c(dome.stage.agent, domeHover.hovered ? "#BAE2774A" : (dome.stage.agentRunning ? "#7AE2774A" : "#4CE2774A"))
        }

        // Subtle orange status glow behind Clawd while actively running
        Image {
            visible: dome.stage.agentRunning && dome.stage.cornerGreetDone
            anchors.centerIn: cornerClawd
            source: dome.stage.isAg ? "../antigravity/assets/glow-orb-blue.svg" : "assets/glow-orb.svg"
            sourceSize: Qt.size(32, 32)
            smooth: true
            width: 29
            height: 29
            opacity: 0.45
        }

        ClawdMascot {
            id: cornerClawd
            visible: !dome.stage.isAg
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: (dome.stage.folded && dome.stage.cornerGreetDone && dome.stage.agentRunning) ? 0 : -1
            anchors.verticalCenterOffset: 1
            unit: 1.25
            initialDelay: 60
            bodyColor: "#E2774A"
            autoWave: false
            typing: dome.stage.folded && dome.stage.cornerGreetDone && dome.stage.agentRunning && dome.stage.domeP > 0.85
            scale: domeHover.hovered ? 1.07 : 1.0
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            onWaveFinished: dome.stage.cornerGreetDone = true
        }

        // Antigravity's mark in its place: it floats gently while agy works
        Image {
            visible: dome.stage.isAg
            anchors.centerIn: cornerClawd
            width: 20; height: 20
            source: "../antigravity/assets/antigravity-mark.png"
            sourceSize: Qt.size(40, 40)
            smooth: true; mipmap: true
            scale: domeHover.hovered ? 1.08 : 1.0
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            property real bob: 0
            transform: Translate { y: agMark.bob }
            id: agMark
            SequentialAnimation on bob {
                running: dome.stage.isAg && dome.stage.agentRunning && dome.stage.folded && dome.stage.domeP > 0.85
                loops: Animation.Infinite
                onRunningChanged: if (!running) agMark.bob = 0
                NumberAnimation { to: -2; duration: 600; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0; duration: 600; easing.type: Easing.InOutSine }
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: dome.stage.folded && dome.stage.domeP > 0.8
            cursorShape: Qt.PointingHandCursor
            onClicked: dome.stage.startUnfold()
        }
    }
}
