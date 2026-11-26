import QtQuick
import QtQuick.Layouts
import "../../"
import "."

Item {
    id: eqView
    property var hostRoot: null
    property int sectionIndex: 0
    property real containerHeight: 235
    readonly property alias presetChoices: presetChoices

    function s(v) { return hostRoot ? hostRoot.s(v) : Scaler.s(v); }

    x: sectionIndex === 0 ? 0 : -parent.width - s(24)
    opacity: sectionIndex === 0 ? 1.0 : 0.0
    visible: opacity > 0.0

    Behavior on x { NumberAnimation { duration: 420; easing.type: Easing.OutQuart } }
    Behavior on opacity { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

    ColumnLayout {
        anchors.fill: parent
        spacing: eqView.s(12)

        Item {
            id: eqPlot
            Layout.fillWidth: true
            Layout.preferredHeight: (eqView.hostRoot && eqView.hostRoot.appearance === "original") ? eqView.s(155) : Math.max(eqView.s(130), eqView.containerHeight - presetChoices.implicitHeight - eqView.s(12))

            Item {
                id: eqSliderRow
                anchors.fill: parent
                z: 1

                Repeater {
                    id: eqBands
                    model: [
                        {"idx": 1, "lbl": "31"}, {"idx": 2, "lbl": "63"}, {"idx": 3, "lbl": "125"},
                        {"idx": 4, "lbl": "250"}, {"idx": 5, "lbl": "500"}, {"idx": 6, "lbl": "1k"},
                        {"idx": 7, "lbl": "2k"}, {"idx": 8, "lbl": "4k"}, {"idx": 9, "lbl": "8k"},
                        {"idx": 10, "lbl": "16k"}
                    ]
                    delegate: MusicEqBandSlider {
                        hostRoot: eqView.hostRoot
                        itemIndex: index
                        bandIdx: modelData.idx
                        bandLabel: modelData.lbl
                        rowWidth: eqSliderRow.width
                        rowHeight: eqSliderRow.height
                    }
                }
            }

            ShaderEffect {
                id: lightningCanvas
                readonly property bool isM3: eqView.hostRoot ? (eqView.hostRoot.appearance === "m3") : false
                width: isM3 ? parent.height : parent.width
                height: isM3 ? parent.width : parent.height
                x: isM3 ? parent.width : 0
                rotation: isM3 ? 90 : 0
                transformOrigin: Item.TopLeft
                opacity: 1.0 - (eqView.hostRoot ? eqView.hostRoot.eqLightningFade : 1.0)
                z: 0

                property real animTime: 0.0
                NumberAnimation on animTime {
                    running: eqView.hostRoot ? eqView.hostRoot.active : false
                    loops: Animation.Infinite
                    from: 0; to: 1000
                    duration: 1000000
                }

                property vector2d itemSize: Qt.vector2d(width, height)
                property real time: animTime
                property real progress: eqView.hostRoot ? eqView.hostRoot.eqLightningProgress : 0
                property real fade: eqView.hostRoot ? eqView.hostRoot.eqLightningFade : 1
                property real scale: eqView.s(1.0)
                property color accentColor: eqView.hostRoot ? eqView.hostRoot.eqAccentColor : ThemeBackend.mauve

                property vector4d bands0: eqView.hostRoot ? Qt.vector4d(
                    eqView.hostRoot.eqData.b1 !== undefined ? Number(eqView.hostRoot.eqData.b1) : 0,
                    eqView.hostRoot.eqData.b2 !== undefined ? Number(eqView.hostRoot.eqData.b2) : 0,
                    eqView.hostRoot.eqData.b3 !== undefined ? Number(eqView.hostRoot.eqData.b3) : 0,
                    eqView.hostRoot.eqData.b4 !== undefined ? Number(eqView.hostRoot.eqData.b4) : 0
                ) : Qt.vector4d(0,0,0,0)
                property vector4d bands1: eqView.hostRoot ? Qt.vector4d(
                    eqView.hostRoot.eqData.b5 !== undefined ? Number(eqView.hostRoot.eqData.b5) : 0,
                    eqView.hostRoot.eqData.b6 !== undefined ? Number(eqView.hostRoot.eqData.b6) : 0,
                    eqView.hostRoot.eqData.b7 !== undefined ? Number(eqView.hostRoot.eqData.b7) : 0,
                    eqView.hostRoot.eqData.b8 !== undefined ? Number(eqView.hostRoot.eqData.b8) : 0
                ) : Qt.vector4d(0,0,0,0)
                property vector4d bands2: eqView.hostRoot ? Qt.vector4d(
                    eqView.hostRoot.eqData.b9 !== undefined ? Number(eqView.hostRoot.eqData.b9) : 0,
                    eqView.hostRoot.eqData.b10 !== undefined ? Number(eqView.hostRoot.eqData.b10) : 0,
                    eqView.s(10),
                    eqView.s(30)
                ) : Qt.vector4d(0,0,10,30)

                fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/vfx/eq_lightning.frag.qsb"
            }
        }

        ColumnLayout {
            id: presetChoices
            enabled: eqView.hostRoot ? eqView.hostRoot.manualEqEnabled : false
            Layout.fillWidth: true
            spacing: eqView.s(7)

            opacity: eqView.hostRoot ? eqView.hostRoot.introPresets : 1.0
            transform: Translate { y: eqView.s(18) * (1 - (eqView.hostRoot ? eqView.hostRoot.introPresets : 1.0)) }

            RowLayout {
                Layout.fillWidth: true
                spacing: eqView.s(8)
                Repeater {
                    model: ["Flat", "Bass", "Treble", "Vocal"]
                    delegate: MusicPresetButton { hostRoot: eqView.hostRoot; name: modelData }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: eqView.s(8)
                Repeater {
                    model: ["Pop", "Rock", "Jazz", "Classic"]
                    delegate: MusicPresetButton { hostRoot: eqView.hostRoot; name: modelData }
                }
            }
        }
    }
}
