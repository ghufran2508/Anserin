import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "../../"
import "../../ui"

Item {
    id: root
    property string appearance: "original"
    property string cover: "original"
    readonly property bool split: appearance === "m3"
    readonly property bool stage: appearance === "m5"
    readonly property bool minimal: appearance === "minimal"
    readonly property bool customStage: stage || minimal
    readonly property string effectiveCover: customStage ? "image" : (["original","record","image"].indexOf(cover) >= 0 ? cover : (split ? "image" : "original"))
    readonly property bool record: effectiveCover !== "image"
    readonly property real unit: width/625
    readonly property real corners: ThemeBackend.clampedBorderRadius * unit
    readonly property real textX: (split ? 28 : stage ? 28 : 245)*unit
    readonly property real textY: (split ? 260 : stage ? 26 : 40)*unit
    readonly property real controlWidth: (split ? 222 : stage ? 569 : 350)*unit
    component Caption: Text {
        color: ThemeBackend.text
        font { family: ThemeBackend.fontFamily; pixelSize: Math.max(6, Math.round(12 * root.unit)) }
        elide: Text.ElideRight
    }
    Rectangle { anchors.fill: parent; color: ThemeBackend.base; radius: root.corners }
    Rectangle { visible: root.split; x: 16*root.unit; y: x; width: 274*root.unit; height: parent.height-2*y; color: ThemeBackend.mantle; radius: root.corners }
    Rectangle { visible: root.split; x: 306*root.unit; y: 16*root.unit; width: 303*root.unit; height: parent.height-2*y; color: ThemeBackend.mantle; radius: root.corners }
    Item {
        id: artwork
        visible: !root.customStage
        x: root.customStage ? 0 : 28*root.unit
        y: root.customStage ? 0 : 28*root.unit
        width: root.customStage ? parent.width : (root.split ? 222 : 190)*root.unit
        height: root.customStage ? parent.height : width
        Rectangle { anchors.fill: parent; color: ThemeBackend.crust; radius: root.record ? width/2 : root.corners }
        Item {
            id: disc
            objectName: "music-preview-disc"
            anchors.fill: parent
            // the record spins like the real player while the preview is on screen
            NumberAnimation on rotation {
                from: 0; to: 360; duration: 5000
                loops: Animation.Infinite
                running: root.record && root.visible
            }
            ImageBox {
                anchors.fill: parent
                anchors.margins: root.record && root.effectiveCover === "record" ? parent.width*.3 : 0
                source: MprisController.artUrl
                cornerRadius: root.record ? width/2 : root.corners
                fillMode: Image.PreserveAspectCrop
            }
            Repeater {
                model: root.record && root.effectiveCover === "record" ? 7 : 0
                Rectangle {
                    required property int index
                    anchors.centerIn: parent
                    width: parent.width*(.96-index*.08); height: width; radius: width/2
                    color: "transparent"; border.color: ThemeBackend.surface1
                }
            }
        }
        Rectangle { visible: root.record; anchors.centerIn: parent; width: parent.width*(root.effectiveCover === "record" ? .044 : .2); height: width; radius: width/2; color: ThemeBackend.crust }
        // an image cover stays straight, wherever the record's spin stopped
        Binding { target: disc; property: "rotation"; value: 0; when: !root.record; restoreMode: Binding.RestoreBindingOrValue }
        RecordTonearm { anchors.fill: parent; visible: root.effectiveCover === "record" }
    }
    Caption { visible: !root.customStage; x: root.textX; y: root.textY; width: root.controlWidth; text: "Music"; font.bold: true; font.pixelSize: Math.max(7, Math.round(19 * root.unit)) }
    Caption { visible: !root.customStage; x: root.textX; y: root.textY+28*root.unit; width: root.controlWidth; text: "Artist"; color: ThemeBackend.subtext0 }
    Row {
        visible: !root.customStage
        x: root.textX; y: root.textY+56*root.unit; spacing: 8*root.unit
        Repeater { model: ["Speaker","Source"]; Caption { required property string modelData; text: modelData; color: ThemeBackend.subtext0 } }
    }
    Item {
        visible: !root.customStage
        x: root.textX; y: (root.split ? 406 : root.stage ? 482 : 156)*root.unit
        width: root.controlWidth; height: 8*root.unit
        Rectangle { anchors.fill: parent; radius: height/2; color: ThemeBackend.surface1 }
        Rectangle { width: parent.width*.4; height: parent.height; radius: height/2; color: ThemeBackend.mauve }
    }
    Caption {
        visible: !root.customStage
        x: root.textX; y: (root.split ? 452 : root.stage ? 514 : 194)*root.unit
        width: root.controlWidth
        text: "󰒮     󰐊     󰒭"; horizontalAlignment: Text.AlignHCenter
        font.family: ThemeBackend.iconFont; font.pixelSize: Math.max(8, Math.round(24 * root.unit))
    }
    Item {
        id: eq
        visible: !root.customStage
        x: (root.split ? 320 : 28)*root.unit
        y: (root.split ? 84 : root.stage ? 200 : 322)*root.unit
        width: (root.split ? 275 : 569)*root.unit
        height: (root.split ? 336 : root.stage ? 170 : 145)*root.unit
        Caption { y: -42*root.unit; text: "EQ     Lyrics"; color: ThemeBackend.mauve }
        Repeater {
            model: root.customStage ? 0 : 10
            Rectangle {
                required property int index
                x: root.split ? 0 : index*eq.width/10
                y: root.split ? index*eq.height/10 : 0
                width: root.split ? eq.width : 9*root.unit
                height: root.split ? 7*root.unit : eq.height
                radius: Math.min(width,height)/2
                color: ThemeBackend.surface1
                Rectangle { width: root.split ? parent.width*.5 : parent.width; height: root.split ? parent.height : parent.height*.5; anchors.bottom: parent.bottom; radius: parent.radius; color: ThemeBackend.mauve }
            }
        }
        Shape {
            visible: root.stage
            anchors.fill: parent
            preferredRendererType: Shape.GeometryRenderer
            ShapePath {
                strokeColor: ThemeBackend.mauve; strokeWidth: 2*root.unit; fillColor: "transparent"
                startX: 0; startY: eq.height*.55
                PathCubic { x: eq.width*.5; y: eq.height*.25; control1X: eq.width*.25; control1Y: eq.height*.55; control2X: eq.width*.25; control2Y: eq.height*.25 }
                PathCubic { x: eq.width; y: eq.height*.55; control1X: eq.width*.75; control1Y: eq.height*.25; control2X: eq.width*.75; control2Y: eq.height*.55 }
            }
        }
        Repeater {
            model: root.stage ? 5 : 0
            Rectangle { required property int index; x: index*(eq.width-width)/4; y: eq.height*([.55,.4,.25,.4,.55][index])-height/2; width: 10*root.unit; height: width; radius: width/2; color: ThemeBackend.text }
        }
    }
    Grid {
        visible: !root.customStage
        x: eq.x; y: eq.y+eq.height+22*root.unit
        width: eq.width; columns: 4; spacing: 8*root.unit
        Repeater {
            model: 8
            Rectangle { width: (eq.width-24*root.unit)/4; height: 14*root.unit; radius: height/2; color: index===0 ? ThemeBackend.mauve : ThemeBackend.surface0 }
        }
    }

    // Minimal ("minimal"): sketch at 625 x 565 (media/minimal/MinimalMusicStage.qml), following its Edit panel
    // choices: Background Orbs / Plain, Visualizer (20 bars), Wave (the light wave behind the top deck)
    Loader {
        active: root.minimal
        sourceComponent: Item {
            readonly property bool orbs: PanelLayout.music.minimalBackground !== "plain"
            readonly property bool bars: PanelLayout.music.minimalBars !== false
            readonly property bool wave: PanelLayout.music.minimalWave !== false
            readonly property color accent: ThemeBackend.mauve
            width: 625; height: 565
            transform: Scale { xScale: root.unit; yScale: root.unit }
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: minimalCorners }
            Rectangle { id: minimalCorners; anchors.fill: parent; radius: ThemeBackend.clampedBorderRadius; visible: false; layer.enabled: true }

            Rectangle { anchors.fill: parent; color: ThemeBackend.base }
            Item {
                visible: parent.orbs
                anchors.fill: parent
                layer.enabled: visible
                layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 64; autoPaddingEnabled: false }
                Repeater {
                    model: [[150, 200, 340, 0.16], [400, 300, 380, 0.13], [300, 420, 280, 0.11]]
                    Rectangle {
                        required property var modelData
                        x: modelData[0] - width / 2; y: modelData[1] - height / 2
                        width: modelData[2]; height: width; radius: width / 2
                        color: ThemeBackend.mauve; opacity: modelData[3]
                    }
                }
            }
            Shape {
                visible: parent.wave
                anchors.fill: parent
                opacity: 0.55
                ShapePath {
                    strokeColor: ThemeBackend.mauve; strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    startX: 220; startY: 150
                    PathCubic { x: 420; y: 140; control1X: 290; control1Y: 90; control2X: 350; control2Y: 200 }
                    PathCubic { x: 610; y: 135; control1X: 490; control1Y: 80; control2X: 560; control2Y: 190 }
                }
            }
            // sleeve + vinyl
            Rectangle { x: 52; y: 50; width: 148; height: 148; radius: 74; color: "#0e1217"; border.width: 1.5; border.color: Qt.rgba(1, 1, 1, 0.16)
                Rectangle { anchors.centerIn: parent; width: 44; height: 44; radius: 22; color: ThemeBackend.mauve } }
            Rectangle {
                x: 20; y: 44; width: 160; height: 160; radius: 22; color: ThemeBackend.surface1
                ImageBox { anchors.fill: parent; source: MprisController.artUrl; cornerRadius: 22; fillMode: Image.PreserveAspectCrop }
            }
            Text { x: 234; y: 62; text: "Minimal Music"; color: ThemeBackend.text; font.family: ThemeBackend.fontFamily; font.pixelSize: 21; font.bold: true }
            Text { x: 234; y: 94; text: "Artist"; color: ThemeBackend.subtext0; font.family: ThemeBackend.fontFamily; font.pixelSize: 13 }
            Row {
                x: 234; y: 144; spacing: 10
                Rectangle { width: 38; height: 38; radius: 19; color: ThemeBackend.surface1; anchors.verticalCenter: parent.verticalCenter }
                Rectangle { width: 52; height: 52; radius: 26; color: ThemeBackend.mauve }
                Rectangle { width: 38; height: 38; radius: 19; color: ThemeBackend.surface1; anchors.verticalCenter: parent.verticalCenter }
            }
            Row {
                visible: parent.bars
                x: 605 - width; y: 154; spacing: 4
                Repeater {
                    model: [8, 14, 22, 30, 18, 26, 32, 20, 12, 24, 30, 16, 10, 22, 28, 18, 12, 20, 14, 8]
                    Rectangle { required property int modelData; width: 4; height: modelData; radius: 2; anchors.verticalCenter: parent.verticalCenter; color: ThemeBackend.mauve }
                }
            }
            Rectangle { x: 20; y: 222; width: 585; height: 4; radius: 2; color: Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.28)
                Rectangle { width: 160; height: 4; radius: 2; color: ThemeBackend.mauve } }
            // console card: tabs + lyrics
            Rectangle {
                x: 14; y: 254; width: 597; height: 297; radius: 20
                color: parent.orbs ? Qt.rgba(ThemeBackend.surface0.r, ThemeBackend.surface0.g, ThemeBackend.surface0.b, 0.76) : ThemeBackend.surface0
                Rectangle {
                    x: 12; y: 12; width: 300; height: 34; radius: 17; color: ThemeBackend.mantle
                    Rectangle { x: 4; y: 4; width: 96; height: 26; radius: 13; color: ThemeBackend.mauve }
                    Row {
                        x: 4; y: 4
                        Repeater {
                            model: ["Lyrics", "Equalizer", "Audio"]
                            Item {
                                required property string modelData; required property int index
                                width: index === 0 ? 96 : 98; height: 26
                                Text { anchors.centerIn: parent; text: modelData; font.family: ThemeBackend.fontFamily; font.pixelSize: 12; font.bold: index === 0; color: index === 0 ? ThemeBackend.base : ThemeBackend.subtext0 }
                            }
                        }
                    }
                }
                Column {
                    x: 22; y: 84; spacing: 18
                    Text { text: "Soft light across the glass"; color: ThemeBackend.text; opacity: 0.6; font.family: ThemeBackend.fontFamily; font.pixelSize: 17; font.bold: true }
                    Text { text: "Every quiet signal"; color: ThemeBackend.mauve; font.family: ThemeBackend.fontFamily; font.pixelSize: 21; font.bold: true }
                    Text { text: "finds a warmer frequency"; color: ThemeBackend.text; opacity: 0.6; font.family: ThemeBackend.fontFamily; font.pixelSize: 17; font.bold: true }
                    Text { text: "in the dark"; color: ThemeBackend.text; opacity: 0.4; font.family: ThemeBackend.fontFamily; font.pixelSize: 17; font.bold: true }
                }
            }
        }
    }

    // Smart ("m5"): sketch of Smart Glasses HUD at 625 x 565 (media/smart/SmartMusicStage.qml):
    // deep smoked obsidian card, left AR HUD clock + hairline scrubber + lyrics + bottom pills, right clipped vinyl disc + progress ring
    Loader {
        active: root.stage
        sourceComponent: Item {
            width: 625; height: 565
            transform: Scale { xScale: root.unit; yScale: root.unit }
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: cardCorners }
            Rectangle { id: cardCorners; anchors.fill: parent; radius: ThemeBackend.clampedBorderRadius; visible: false; layer.enabled: true }

            Rectangle { anchors.fill: parent; color: "#06080c" }

            // Right clipped vinyl disc + circular progress arc
            Item {
                x: 625 - 196; y: (565 - 340) * 0.5; width: 340; height: 340
                Shape {
                    anchors.centerIn: parent; width: 372; height: 372
                    ShapePath {
                        strokeColor: Qt.rgba(1, 1, 1, 0.16); strokeWidth: 2; fillColor: "transparent"
                        PathAngleArc { centerX: 186; centerY: 186; radiusX: 178; radiusY: 178; startAngle: 0; sweepAngle: 360 }
                    }
                    ShapePath {
                        strokeColor: ThemeBackend.mauve; strokeWidth: 3.5; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 186; centerY: 186; radiusX: 178; radiusY: 178; startAngle: -90; sweepAngle: -105 }
                    }
                }
                Rectangle {
                    anchors.fill: parent; radius: 170; color: "#11151e"
                    border.width: 2; border.color: Qt.rgba(1, 1, 1, 0.25)
                    ImageBox {
                        anchors.fill: parent
                        source: MprisController.artUrl
                        cornerRadius: 170
                        fillMode: Image.PreserveAspectCrop
                    }
                    Rectangle { anchors.centerIn: parent; width: 58; height: 58; radius: 29; color: "#06080c"; border.width: 2; border.color: ThemeBackend.mauve }
                }
            }

            // Left HUD stack sketch
            Column {
                x: 28; y: 28; width: 350; spacing: 14
                Column {
                    width: parent.width; spacing: 6
                    Text { text: "01:30  / 03:58"; color: "#ffffff"; font.family: ThemeBackend.fontFamily; font.pixelSize: 38; font.weight: Font.ExtraLight }
                    Rectangle { width: 244; height: 2; color: Qt.rgba(1, 1, 1, 0.18); Rectangle { width: 112; height: 2; color: "#ffffff" } }
                    Text { text: "Smart Music"; color: "#ffffff"; font.family: ThemeBackend.fontFamily; font.pixelSize: 20; font.weight: Font.Light }
                    Text { text: "Speaker · via Player"; color: Qt.rgba(1, 1, 1, 0.65); font.family: ThemeBackend.fontFamily; font.pixelSize: 12; font.weight: Font.Light }
                }
                Rectangle { width: 244; height: 1; color: Qt.rgba(1, 1, 1, 0.16) }
                Column {
                    width: parent.width; spacing: 8; topPadding: 34
                    Text { text: "Floating glass lyrics"; color: "#ffffff"; font.family: ThemeBackend.fontFamily; font.pixelSize: 16; font.weight: Font.Normal }
                    Text { text: "Liquid Mercury EQ ready"; color: Qt.rgba(1, 1, 1, 0.45); font.family: ThemeBackend.fontFamily; font.pixelSize: 12; font.weight: Font.ExtraLight }
                }
            }

            // Bottom bar sketch
            Row {
                x: 28; y: 565 - 28 - 40; spacing: 10
                Rectangle { width: 36; height: 36; radius: 18; color: "transparent"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22) }
                Rectangle { width: 42; height: 42; radius: 21; color: "#ffffff" }
                Rectangle { width: 36; height: 36; radius: 18; color: "transparent"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22) }
                Rectangle { width: 96; height: 36; radius: 18; color: Qt.rgba(1, 1, 1, 0.08); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.20) }
                Rectangle { width: 84; height: 36; radius: 18; color: Qt.rgba(1, 1, 1, 0.08); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.20) }
            }
        }
    }
}
