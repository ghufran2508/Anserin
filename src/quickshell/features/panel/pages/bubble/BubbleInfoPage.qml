import QtQuick
import QtQuick.Shapes
import "../../../../"
import "."
import "BubbleLogic.js" as B

// Bubble detail sheet content: glyph/title, primary metric, kind-specific chart/water/gauge, facts, and ranked lists.
Column {
    id: info
    property var pageRef
    property var shellRef
    property var d: null
    property bool big: false
    property bool moving: true
    readonly property real phase: moving && pageRef ? pageRef.phase : 0.5
    readonly property real sweep: moving && pageRef ? pageRef.sweep : 0.5
    readonly property string kind: d ? d.kind : ""
    spacing: 16

    Column {
        width: parent.width
        spacing: 4
        Row {
            spacing: 10
            BubbleGlyph { anchors.verticalCenter: parent.verticalCenter; kind: info.kind; color: info.d ? info.d.color : "transparent" }
            Text {
                width: Math.min(implicitWidth, info.width - 60); elide: Text.ElideRight; text: info.d ? info.d.title : ""
                font.family: info.shellRef.fDisplay; font.pixelSize: 20; font.weight: Font.DemiBold; color: info.pageRef.fg
            }
        }
        Text {
            width: parent.width - 40; elide: Text.ElideRight; text: info.d ? info.d.sub : ""
            font.family: info.shellRef.fMono; font.pixelSize: 12; color: Qt.alpha(info.pageRef.fg, 0.62)
        }
    }

    Row {
        BubbleFlowText {
            id: infoNum; target: info.d ? info.d.num : ""
            font.family: info.shellRef.fDisplay; font.pixelSize: 56; font.weight: Font.DemiBold
            color: info.d ? info.d.color : info.pageRef.fg
        }
        Text {
            anchors.baseline: infoNum.baseline; text: info.d ? "  " + info.d.unit : ""
            font.family: info.shellRef.fMono; font.pixelSize: 15; color: Qt.alpha(info.pageRef.fg, 0.62)
        }
    }

    Loader {
        width: parent.width
        sourceComponent: ({ cpu: cpuLook, mem: memLook, temp: tempLook, net: ioLook, disk: ioLook, app: histLook, group: histLook })[info.kind] || null
    }
    BubbleFacts { pageRef: info.pageRef; shellRef: info.shellRef; items: info.d ? info.d.facts.filter(f => info.big || !f.full) : [] }
    BubbleInfoList { pageRef: info.pageRef; shellRef: info.shellRef; list: info.d ? info.d.list2 : null; big: info.big }
    BubbleInfoList { pageRef: info.pageRef; shellRef: info.shellRef; list: info.d ? info.d.list : null; big: info.big }

    Component {
        id: cpuLook
        Column {
            width: parent ? parent.width : 0
            spacing: 12
            Rectangle {
                width: parent.width; height: info.big ? 96 : 72; radius: 12; color: Qt.alpha(info.pageRef.fg, 0.06)
                BubbleChart { pageRef: info.pageRef; anchors.fill: parent; anchors.margins: 6; values: info.d ? info.d.hist : []; phase: info.phase; sweep: info.sweep }
            }
            Row {
                id: coreRow
                readonly property var cores: info.d ? info.d.cores : []
                width: parent.width
                spacing: 5
                Repeater {
                    model: coreRow.cores.length
                    Column {
                        required property int index
                        readonly property real v: coreRow.cores[index] || 0
                        width: (coreRow.width - 5 * (coreRow.cores.length - 1)) / Math.max(1, coreRow.cores.length)
                        spacing: 4
                        Rectangle {
                            width: parent.width; height: 40; radius: 6; color: Qt.alpha(info.pageRef.fg, 0.08)
                            BubbleWater { pageRef: info.pageRef; anchors.fill: parent; radius: 6; level: parent.parent.v / 100; period: 2400 + parent.parent.index * 260; moving: info.moving }
                        }
                        BubbleFlowText { anchors.horizontalCenter: parent.horizontalCenter; target: String(Math.round(parent.v)); font.family: info.shellRef.fMono; font.pixelSize: 11; color: Qt.alpha(info.pageRef.fg, 0.7) }
                    }
                }
            }
        }
    }

    Component {
        id: memLook
        Column {
            width: parent ? parent.width : 0
            spacing: 10
            Rectangle {
                width: parent.width; height: 22; radius: 8; color: Qt.alpha(info.pageRef.fg, 0.1); clip: true
                Row {
                    spacing: 3
                    Rectangle { width: info.d ? parent.parent.width * info.d.memApps / info.pageRef.vTotal : 0; height: 22; radius: 8; color: info.pageRef.fgAccent
                                Behavior on width { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } } }
                    Rectangle { width: info.d ? parent.parent.width * info.d.memCache / info.pageRef.vTotal : 0; height: 22; radius: 8; color: Qt.alpha(info.pageRef.fg, 0.4)
                                Behavior on width { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } } }
                }
            }
            BubbleLegend {
                pageRef: info.pageRef; shellRef: info.shellRef
                items: info.d ? [{ t: "Apps " + info.d.memApps.toFixed(1), a: 1 }, { t: "Cache " + info.d.memCache.toFixed(1), a: 0.4 }, { t: "Free " + info.d.memFree.toFixed(1), a: 0.12 }] : []
            }
        }
    }

    Component {
        id: tempLook
        Item {
            width: parent ? parent.width : 0; height: 62
            readonly property real pct: B.clamp((info.pageRef.vTemp - 30) / 70, 0, 1)
            Rectangle {
                x: (parent.width - width) * parent.pct
                width: markText.implicitWidth + 20; height: 22; radius: 11; color: info.pageRef.fgAccent
                BubbleFlowText { id: markText; anchors.centerIn: parent; target: Math.round(info.pageRef.vTemp) + "°C"; font.family: info.shellRef.fMono; font.pixelSize: 12; font.weight: Font.Medium; color: ThemeBackend.crust }
            }
            Rectangle {
                y: 30; width: parent.width; height: 8; radius: 4; color: Qt.alpha(info.pageRef.fg, 0.1); clip: true
                Rectangle { width: parent.width * parent.parent.pct; height: 8; radius: 4; color: info.pageRef.fgAccent }
            }
            Repeater {
                model: [{ t: "30°", f: 0 }, { t: "50°", f: 0.286 }, { t: "70°", f: 0.571 }, { t: "90°", f: 0.857 }, { t: "100°", f: 1 }]
                Text {
                    required property var modelData
                    y: 46
                    x: modelData.f === 0 ? 0 : modelData.f === 1 ? parent.width - implicitWidth : parent.width * modelData.f - implicitWidth / 2
                    text: modelData.t; font.family: info.shellRef.fMono; font.pixelSize: 11; color: Qt.alpha(info.pageRef.fg, 0.62)
                }
            }
        }
    }

    Component {
        id: ioLook
        Rectangle {
            id: ioBox
            width: parent ? parent.width : 0; height: info.big ? 150 : 118
            radius: 12; color: Qt.alpha(info.pageRef.fg, 0.06); clip: true
            readonly property var io: info.d && info.d.io ? info.d.io : null
            readonly property var lines: io && io.up.length > 2 ? B.twoWay(io.up, io.down, info.phase, width - 12, height, io.maxUp, io.maxDown, 40) : null
            Rectangle { y: parent.height / 2; width: parent.width; height: 1; color: Qt.alpha(info.pageRef.fg, 0.12) }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: "transparent"; fillColor: Qt.alpha(info.pageRef.fgAccent, 0.14); PathSvg { path: ioBox.lines ? ioBox.lines.upArea : "M0,0" } }
                ShapePath { strokeColor: "transparent"; fillColor: Qt.alpha(info.pageRef.fg, 0.08); PathSvg { path: ioBox.lines ? ioBox.lines.downArea : "M0,0" } }
                ShapePath { strokeColor: info.pageRef.fgAccent; strokeWidth: 2.6; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                            PathSvg { path: ioBox.lines ? ioBox.lines.upLine : "M0,0" } }
                ShapePath { strokeColor: Qt.alpha(info.pageRef.fg, 0.6); strokeWidth: 2.6; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                            PathSvg { path: ioBox.lines ? ioBox.lines.downLine : "M0,0" } }
            }
            BubbleDot { pageRef: info.pageRef; visible: !!ioBox.lines; color: info.pageRef.fgAccent; cx: ioBox.width - 12; cy: ioBox.lines ? ioBox.lines.upY : 0 }
            BubbleDot { pageRef: info.pageRef; visible: !!ioBox.lines; color: Qt.alpha(info.pageRef.fg, 0.8); cx: ioBox.width - 12; cy: ioBox.lines ? ioBox.lines.downY : 0 }
            BubbleLegend {
                pageRef: info.pageRef; shellRef: info.shellRef; x: 12; y: 10; spacing: 14
                items: info.d && info.d.legend ? [{ t: info.d.legend[0], a: 1 }, { t: info.d.legend[1], a: 0.6 }] : []
            }
        }
    }

    Component {
        id: histLook
        Rectangle {
            width: parent ? parent.width : 0; height: 80; radius: 12; color: Qt.alpha(info.pageRef.fg, 0.06)
            BubbleChart { pageRef: info.pageRef; anchors.fill: parent; anchors.margins: 6; values: info.d && info.d.hist ? info.d.hist : []; phase: info.phase; sweep: info.sweep }
        }
    }
}
