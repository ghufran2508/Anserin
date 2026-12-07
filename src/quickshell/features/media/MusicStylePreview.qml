import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "../../"
import "../../ui"

Item {
    id: root
    property string appearance: "original"
    property string cover: "original"
    // this style's lyrics look (panel.music.<style>Lyrics): for Code the Smart and Minimal sketches show a few still
    // lines of Code Lyrics, the last one half typed; for Words one word; else their Classic lines
    property string lyricsLook: "classic"
    readonly property bool codeLyrics: lyricsLook === "code"
    readonly property bool wordLyrics: lyricsLook === "words"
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
    component CodeSample: Loader {
        id: sample
        property real fontSize: 14
        active: root.codeLyrics
        visible: active
        onLoaded: item.fontSize = Qt.binding(() => sample.fontSize)
        sourceComponent: CodeLyricsView {
            lines: [{ time: 0, text: "Soft light across the glass" }, { time: 2, text: "Every quiet signal" },
                    { time: 4, text: "finds a warmer frequency" }, { time: 6, text: "in the dark" }]
            title: "Quiet Signal"
            playing: false
            clockTime: 6.5
            background: "transparent"
        }
    }
    component WordsSample: Text {
        visible: root.wordLyrics
        text: "signal"
        horizontalAlignment: Text.AlignHCenter
        color: ThemeBackend.text
        font.family: ThemeBackend.fontFamily
        font.weight: Font.Medium
    }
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
        Caption { y: -42*root.unit; text: "EQ     Lyrics     Audio"; color: ThemeBackend.mauve }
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

    // Minimal ("minimal"): sketch at 625 x 565 (media/minimal/MinimalMusicStage.qml), following its Edit module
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
                CodeSample { x: 8; y: 62; width: parent.width - 16; height: parent.height - 70; fontSize: 15 }
                WordsSample { x: 22; y: 62; width: parent.width - 44; height: parent.height - 70; verticalAlignment: Text.AlignVCenter; font.pixelSize: 44 }
                Column {
                    visible: root.lyricsLook !== "code" && !root.wordLyrics
                    x: 22; y: 84; spacing: 18
                    Text { text: "Soft light across the glass"; color: ThemeBackend.text; opacity: 0.6; font.family: ThemeBackend.fontFamily; font.pixelSize: 17; font.bold: true }
                    Text { text: "Every quiet signal"; color: ThemeBackend.mauve; font.family: ThemeBackend.fontFamily; font.pixelSize: 21; font.bold: true }
                    Text { text: "finds a warmer frequency"; color: ThemeBackend.text; opacity: 0.6; font.family: ThemeBackend.fontFamily; font.pixelSize: 17; font.bold: true }
                    Text { text: "in the dark"; color: ThemeBackend.text; opacity: 0.4; font.family: ThemeBackend.fontFamily; font.pixelSize: 17; font.bold: true }
                }
            }
        }
    }

    // Smart ("m5"): sketch at 625 x 565 (media/smart/SmartMusicStage.qml) following its Edit module choices:
    // Tone Mirror / Theme (m5Tone) and Background Orbs / Plain (m5Background). Left: clock, title, output and
    // source rows, Classic-style lyrics, bottom bar; right: the clipped vinyl with its glowing seek arc.
    Loader {
        active: root.stage
        sourceComponent: Item {
            id: smartSketch
            readonly property bool toneTheme: PanelLayout.music.m5Tone === "theme"
            readonly property bool orbs: PanelLayout.music.m5Background !== "plain"
            readonly property bool light: ThemeBackend.isLightTheme
            readonly property color mirror: light ? "#151a24" : "#ffffff"
            readonly property color ink: toneTheme ? Qt.tint(mirror, Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.18)) : mirror
            readonly property color accent: toneTheme ? ThemeBackend.mauve : mirror
            function soft(a) { return Qt.rgba(ink.r, ink.g, ink.b, a); }
            width: 625; height: 565
            transform: Scale { xScale: root.unit; yScale: root.unit }
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: smartCorners }
            Rectangle { id: smartCorners; anchors.fill: parent; radius: ThemeBackend.clampedBorderRadius; visible: false; layer.enabled: true }

            Rectangle { anchors.fill: parent; color: ThemeBackend.base }
            Item {
                visible: smartSketch.orbs
                anchors.fill: parent
                layer.enabled: visible
                layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 64; autoPaddingEnabled: false }
                Repeater {
                    model: [[210, 300, 330, 0.15], [420, 200, 360, 0.12], [330, 450, 280, 0.10]]
                    Rectangle {
                        required property var modelData
                        x: modelData[0] - width / 2; y: modelData[1] - height / 2
                        width: modelData[2]; height: width; radius: width / 2
                        color: ThemeBackend.mauve; opacity: modelData[3]
                    }
                }
            }

            // right: clipped vinyl + seek arc over its left half
            Item {
                x: 597 - 186; y: 281 - 186; width: 372; height: 372
                Rectangle {
                    anchors.centerIn: parent; width: 340; height: 340; radius: 170
                    color: smartSketch.light ? "#e9edf4" : "#0b0e14"
                    border.width: 1; border.color: smartSketch.soft(0.18)
                    Repeater {
                        model: [300, 260, 220, 180, 140]
                        Rectangle {
                            required property int modelData
                            anchors.centerIn: parent; width: modelData; height: modelData; radius: modelData / 2
                            color: "transparent"; border.width: 1; border.color: smartSketch.soft(0.07)
                        }
                    }
                    Rectangle {
                        anchors.centerIn: parent; width: 62; height: 62; radius: 31
                        color: ThemeBackend.base; border.width: 2; border.color: smartSketch.accent
                    }
                }
                Shape {
                    anchors.fill: parent
                    ShapePath {
                        strokeColor: smartSketch.soft(0.14); strokeWidth: 1.3; fillColor: "transparent"
                        PathAngleArc { centerX: 186; centerY: 186; radiusX: 179; radiusY: 179; startAngle: 0; sweepAngle: 360 }
                    }
                    ShapePath {
                        strokeColor: smartSketch.accent; strokeWidth: 2.8; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 186; centerY: 186; radiusX: 179; radiusY: 179; startAngle: -90; sweepAngle: -70 }
                    }
                }
            }

            // left: clock, title, rows, lyrics
            Column {
                x: 32; y: 30; width: 380; spacing: 0
                Row {
                    spacing: 8
                    Text { text: "01:30"; color: smartSketch.ink; font.family: ThemeBackend.fontFamily; font.pixelSize: 46; font.weight: Font.Light }
                    Text { anchors.baseline: parent.children[0].baseline; text: "/ 03:30"; color: smartSketch.soft(0.46); font.family: ThemeBackend.fontFamily; font.pixelSize: 14 }
                }
                Item { width: 1; height: 8 }
                Text { text: "Smart Music"; color: smartSketch.ink; font.family: ThemeBackend.fontFamily; font.pixelSize: 21 }
                Item { width: 1; height: 6 }
                Text { text: "Artist, Album"; color: smartSketch.soft(0.74); font.family: ThemeBackend.fontFamily; font.pixelSize: 13 }
                Item { width: 1; height: 18 }
                Text { text: "Speaker, 35%"; color: smartSketch.soft(0.74); font.family: ThemeBackend.fontFamily; font.pixelSize: 13 }
                Item { width: 1; height: 12 }
                Text { text: "Via Player"; color: smartSketch.soft(0.74); font.family: ThemeBackend.fontFamily; font.pixelSize: 13 }
                Item { width: 1; height: 16 }
                Rectangle { width: 230; height: 1; color: smartSketch.soft(0.16) }
                Item { width: 1; height: 24 }
                CodeSample { x: -10; width: 390; height: 200; fontSize: 13 }
                WordsSample { width: 360; height: 200; verticalAlignment: Text.AlignVCenter; font.pixelSize: 40 }
                Column {
                    visible: root.lyricsLook !== "code" && !root.wordLyrics
                    spacing: 14
                    Text { text: "Soft light across the glass"; color: smartSketch.ink; opacity: 0.38; font.family: ThemeBackend.fontFamily; font.pixelSize: 15; font.bold: true }
                    Text { text: "Every quiet signal"; color: smartSketch.ink; opacity: 0.6; font.family: ThemeBackend.fontFamily; font.pixelSize: 16; font.bold: true }
                    Text { text: "finds a warmer frequency"; color: smartSketch.accent; font.family: ThemeBackend.fontFamily; font.pixelSize: 18; font.bold: true }
                    Text { text: "in the dark"; color: smartSketch.ink; opacity: 0.6; font.family: ThemeBackend.fontFamily; font.pixelSize: 16; font.bold: true }
                }
            }

            // bottom bar
            Row {
                x: 32; y: 565 - 32 - 44; spacing: 10
                Rectangle { width: 36; height: 36; radius: 18; anchors.verticalCenter: parent.verticalCenter; color: smartSketch.soft(0.08); border.width: 1; border.color: smartSketch.soft(0.18) }
                Rectangle { width: 44; height: 44; radius: 22; color: smartSketch.accent }
                Rectangle { width: 36; height: 36; radius: 18; anchors.verticalCenter: parent.verticalCenter; color: smartSketch.soft(0.08); border.width: 1; border.color: smartSketch.soft(0.18) }
                Rectangle { width: 102; height: 36; radius: 18; anchors.verticalCenter: parent.verticalCenter; color: smartSketch.soft(0.08); border.width: 1; border.color: smartSketch.soft(0.18) }
                Rectangle { width: 88; height: 36; radius: 18; anchors.verticalCenter: parent.verticalCenter; color: smartSketch.soft(0.08); border.width: 1; border.color: smartSketch.soft(0.18) }
            }
        }
    }
}
