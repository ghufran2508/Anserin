import QtQuick
import QtQuick.Shapes
import "BubbleLogic.js" as B

// Single bubble node inside BubbleMonitor's physics world (process, app group, or metric dial).
Item {
    id: bub
    property var pageRef
    property var shellRef
    required property string nid
    property string type: ""
    property string key: ""
    property string kind: ""
    property string name: ""
    property real rad: 0
    property real sq: 0
    property real sqA: 0
    property real wv: 0
    property bool grab: false
    property bool paused: false
    property bool hot: false
    property string value: ""
    property real pct: 0.01
    property real dialRad: 0

    function sync(o) {
        type = o.type; key = o.key || ""; kind = o.kind || ""; name = o.name || "";
        rad = o.ef; x = o.x - o.ef; y = o.y - o.ef;
        sq = o.sq; sqA = o.sqA; wv = o.w * Math.sin(o.ph);
        grab = !!o.grab; paused = !!o.paused;
        hot = o.type !== "metric" && o.cpu > pageRef.hotCpu && !o.paused && !o.dying;
        if (o.type === "metric") {
            pct = Math.round(pageRef.dialFrac(key) * 200) / 200;
            dialRad = Math.round(o.ef * 2) / 2;
            value = pageRef.dialText(key);
        } else value = o.paused ? "Paused" : o.cpu.toFixed(o.cpu < 10 ? 1 : 0) + "%";
    }
    Component.onCompleted: {
        if (pageRef) {
            pageRef.bubbleItems[nid] = bub;
            const o = pageRef.world.find(nid);
            if (o) sync(o);
        }
    }
    Component.onDestruction: { if (pageRef) delete pageRef.bubbleItems[nid]; }

    readonly property bool metric: type === "metric"
    readonly property bool app: type === "group"
    readonly property real lift: grab ? 1.08 : 1
    readonly property color fillColor: app ? shellRef.cWhite : metric ? shellRef.cPanel : paused ? "transparent" : kind === "dev" ? shellRef.cAccent : kind === "sys" ? shellRef.cPanel : shellRef.cText
    readonly property color textColor: metric ? shellRef.cText : paused ? shellRef.cMuted : kind === "sys" ? shellRef.cText : shellRef.cInk
    width: 2 * rad; height: 2 * rad
    z: grab ? 10 : 0
    transform: [
        Rotation { origin.x: bub.rad; origin.y: bub.rad; angle: -bub.sqA },
        Scale { origin.x: bub.rad; origin.y: bub.rad; xScale: 1 - bub.sq; yScale: 1 + bub.sq * 0.55 },
        Rotation { origin.x: bub.rad; origin.y: bub.rad; angle: bub.sqA },
        Scale { origin.x: bub.rad; origin.y: bub.rad; xScale: (1 + bub.wv) * bub.lift; yScale: (1 - bub.wv) * bub.lift }
    ]

    Rectangle {
        id: hotRing
        visible: bub.hot
        anchors.centerIn: parent
        property real grow: 0
        width: bub.width + 2 * grow; height: width; radius: width / 2
        color: "transparent"; border.width: 2; border.color: bub.shellRef.cHot
        opacity: 0.6 * (1 - grow / 18)
        NumberAnimation on grow { running: bub.hot && bub.pageRef.visible; from: 0; to: 18; duration: 1600; loops: Animation.Infinite; easing.type: Easing.OutCubic }
    }
    Rectangle {
        visible: bub.app
        anchors.centerIn: parent
        width: bub.width + 10; height: width; radius: width / 2
        color: "transparent"; border.width: 2; border.color: Qt.alpha(bub.shellRef.cWhite, 0.3)
    }
    Rectangle {
        visible: bub.grab
        anchors.centerIn: parent; anchors.verticalCenterOffset: 10
        width: bub.width + 8; height: width; radius: width / 2
        color: Qt.alpha("#000000", 0.35)
    }
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: bub.fillColor
        border.width: bub.metric ? 1 : (!bub.paused && bub.kind === "sys" ? 1.5 : 0)
        border.color: bub.metric ? bub.shellRef.cLine : bub.shellRef.cMuted
    }
    Shape {
        visible: bub.paused
        anchors.fill: parent
        ShapePath {
            strokeColor: bub.shellRef.cLine2; strokeWidth: 1.5; fillColor: "transparent"
            strokeStyle: ShapePath.DashLine; dashPattern: [3, 3]
            PathAngleArc { centerX: bub.rad; centerY: bub.rad; radiusX: Math.max(0, bub.rad - 1); radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
    }
    Shape {
        visible: bub.metric
        x: bub.rad - bub.dialRad; y: x
        width: 2 * bub.dialRad; height: width
        ShapePath {
            strokeColor: bub.shellRef.cLine; strokeWidth: bub.dialRad * 0.1; fillColor: "transparent"
            PathAngleArc { centerX: bub.dialRad; centerY: bub.dialRad; radiusX: bub.dialRad * 0.9; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeColor: bub.metric ? bub.pageRef.metricColor(bub.key) : "transparent"; strokeWidth: bub.dialRad * 0.1; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: bub.dialRad; centerY: bub.dialRad; radiusX: bub.dialRad * 0.9; radiusY: radiusX; startAngle: -90; sweepAngle: bub.pct * 360 }
        }
    }
    Column {
        anchors.centerIn: parent
        spacing: 1
        readonly property bool tiny: !bub.metric && bub.rad * bub.pageRef.camZ < 22
        readonly property bool small: !bub.metric && bub.rad < 42
        visible: !tiny
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: bub.metric && bub.key === "net" ? "Net ↓" : bub.name
            width: Math.min(implicitWidth, bub.rad * 2 - 14); elide: Text.ElideRight
            font.family: bub.metric ? bub.shellRef.fMono : bub.shellRef.fDisplay
            font.pixelSize: Math.round(bub.metric ? Math.max(6, bub.rad * 0.17) : B.clamp(bub.rad * 0.28, 10, 19))
            font.weight: bub.metric ? Font.Normal : Font.DemiBold
            color: bub.metric ? bub.shellRef.cMuted : bub.textColor
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !parent.small
            text: bub.value
            font.family: bub.metric ? bub.shellRef.fDisplay : bub.shellRef.fMono
            font.pixelSize: Math.round(bub.metric ? Math.max(8, bub.rad * 0.4) : B.clamp(bub.rad * 0.2, 7, 14))
            font.weight: bub.metric ? Font.Medium : Font.Normal
            opacity: bub.metric ? 1 : 0.75
            color: bub.textColor
        }
    }
}
