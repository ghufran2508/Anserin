import QtQuick
import QtQuick.Effects
import "../../"
import "../../ui"
import "."

Item {
    id: coverVisual
    property var hostRoot: null
    readonly property alias vinylBase: vinylBase

    function s(v) { return hostRoot ? hostRoot.s(v) : Scaler.s(v); }

    property real availableRadius: width / 2
    property real dynMargin: 0
    property real artRadius: availableRadius * .86
    property real maxBarHeight: availableRadius - artRadius
    property real barWidth: Math.max(s(2), (2 * Math.PI * artRadius) / (hostRoot ? hostRoot.barCount : 32) * 0.65)

    ImageBox {
        id: photoCover
        objectName: "music-photo"
        anchors.fill: parent
        visible: coverVisual.hostRoot ? (coverVisual.hostRoot.coverMode === "image") : false
        source: (visible && coverVisual.hostRoot) ? coverVisual.hostRoot.activeArtUrl : ""
        fillMode: Image.PreserveAspectCrop
        cornerRadius: ThemeBackend.borderRadius
        backgroundColor: ThemeBackend.mantle
        Text {
            anchors.centerIn: parent
            visible: !photoCover.source
            text: "󰝚"; font.family: ThemeBackend.iconFont
            font.pixelSize: parent.width * .26; color: ThemeBackend.overlay1
        }
    }

    Loader {
        objectName: "music-image-visualizer"
        anchors.fill: parent
        active: coverVisual.hostRoot ? (coverVisual.hostRoot.active && coverVisual.hostRoot.coverMode === "image" && coverVisual.hostRoot.coverVisualizerEnabled) : false
        sourceComponent: Item {
            id: photoSpectrum
            readonly property real inset: Math.min(ThemeBackend.borderRadius, width / 8, height / 8)
            readonly property real depth: coverVisual.s(18)
            Repeater {
                model: 4
                Visualizer {
                    required property int index
                    objectName: "music-image-visualizer-edge-" + index
                    vertical: index % 2 === 1
                    x: vertical ? (index === 1 ? photoSpectrum.width - width : 0) : photoSpectrum.inset
                    y: vertical ? photoSpectrum.inset : (index === 2 ? photoSpectrum.height - height : 0)
                    width: vertical ? photoSpectrum.depth : photoSpectrum.width - 2 * photoSpectrum.inset
                    height: vertical ? photoSpectrum.height - 2 * photoSpectrum.inset : photoSpectrum.depth
                    alignment: index === 0 || index === 3 ? "start" : "end"
                    active: coverVisual.hostRoot ? coverVisual.hostRoot.cavaRegistered : false
                    count: Math.max(8, Math.round((vertical ? height : width) / coverVisual.s(7)))
                    color: ThemeBackend.mauve
                    mirrored: false
                    curve: 1.15
                    threshold: 0
                    gamma: 1.08
                    rise: .55; fall: .55
                    spacing: coverVisual.s(2)
                    minLength: coverVisual.s(2)
                    maxLength: photoSpectrum.depth
                    opacityBase: .4; opacityRange: .6
                    tintStrength: .45
                }
            }
        }
    }

    Item {
        id: discAndVisGroup
        objectName: "music-record-effects"
        visible: coverVisual.hostRoot ? (coverVisual.hostRoot.coverMode !== "image") : true
        anchors.centerIn: parent
        width: coverVisual.artRadius * 2
        height: coverVisual.artRadius * 2

        readonly property bool isPlaying: coverVisual.hostRoot && coverVisual.hostRoot.targetPlayer && coverVisual.hostRoot.targetPlayer.isPlaying
        readonly property real bassLvl: coverVisual.hostRoot ? coverVisual.hostRoot.bassLevel : 0
        readonly property real kickLvl: coverVisual.hostRoot ? coverVisual.hostRoot.kickLevel : 0

        property real targetScale: isPlaying ? (1.0 + (bassLvl * 0.0135) + (kickLvl * 0.027)) : 0.90
        property real targetBounceY: isPlaying ? -(kickLvl * coverVisual.artRadius * 0.02025) : 0
        property real targetTilt: isPlaying ? (bassLvl - 0.3) * 0.9 : 0

        anchors.verticalCenterOffset: targetBounceY
        rotation: targetTilt
        scale: targetScale

        Behavior on anchors.verticalCenterOffset { SpringAnimation { spring: 4.8; damping: 0.38; mass: 0.85 } }
        Behavior on rotation { SpringAnimation { spring: 2.8; damping: 0.52; mass: 0.95 } }
        Behavior on scale { SpringAnimation { spring: 5.2; damping: 0.35; mass: 0.75 } }

        Rectangle {
            anchors.centerIn: parent
            width: (coverVisual.artRadius * 2) + (coverVisual.maxBarHeight * 2.2)
            height: width
            radius: width / 2
            color: ThemeBackend.mauve || "#cba6f7"
            opacity: discAndVisGroup.isPlaying ? (0.005 + (discAndVisGroup.bassLvl * 0.035)) : 0.0
            scale: 0.985 + (discAndVisGroup.bassLvl * 0.0375)
            Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
            Behavior on scale { SpringAnimation { spring: 4.2; damping: 0.38; mass: 0.8 } }
        }

        Rectangle {
            anchors.centerIn: parent
            width: (coverVisual.artRadius * 2) + (coverVisual.maxBarHeight * 1.5)
            height: width
            radius: width / 2
            color: ThemeBackend.mauve || "#cba6f7"
            opacity: discAndVisGroup.isPlaying ? (0.01 + (discAndVisGroup.kickLvl * 0.055)) : 0.0
            scale: 0.992 + (discAndVisGroup.kickLvl * 0.02625)
            Behavior on opacity { NumberAnimation { duration: 40; easing.type: Easing.OutCubic } }
            Behavior on scale { SpringAnimation { spring: 5.2; damping: 0.34; mass: 0.6 } }
        }

        Visualizer {
            objectName: "music-cover-visualizer"
            visible: coverVisual.hostRoot ? (coverVisual.hostRoot.active && coverVisual.hostRoot.coverVisualizerEnabled) : false
            anchors.centerIn: parent
            width: (coverVisual.artRadius + coverVisual.maxBarHeight * 1.4) * 2 + 2
            height: width
            active: coverVisual.hostRoot ? coverVisual.hostRoot.cavaRegistered : false
            count: coverVisual.hostRoot ? coverVisual.hostRoot.barCount : 32
            color: ThemeBackend.mauve || "#cba6f7"
            mirrored: false
            curve: 1.15
            threshold: 0.0
            gamma: 1.08
            rise: 0.55
            fall: 0.55
            ringRadius: coverVisual.artRadius
            ringBarWidth: coverVisual.barWidth
            maxLength: coverVisual.maxBarHeight * 1.4
            minLength: coverVisual.s(2)
            opacityBase: 0.4
            opacityRange: 0.6
            tintStrength: 0.45
        }

        Item {
            id: discContainer
            anchors.fill: parent
            property real borderWidth: 0

            Rectangle {
                z: -1
                anchors.centerIn: parent
                width: parent.width + coverVisual.s(12)
                height: parent.height + coverVisual.s(12)
                radius: width / 2
                color: ThemeBackend.mauve || "#cba6f7"
                opacity: discAndVisGroup.isPlaying ? (0.35 + discAndVisGroup.kickLvl * 0.25) : 0.0
                Behavior on opacity { NumberAnimation { duration: 500 } }
                layer.enabled: true
                layer.effect: MultiEffect { blurEnabled: true; blurMax: 32; blur: 1.0 }
            }

            Rectangle {
                id: vinylBase
                objectName: "music-record-disc"
                anchors.fill: parent
                radius: (coverVisual.hostRoot && coverVisual.hostRoot.coverMode === "image") ? ThemeBackend.borderRadius : width / 2
                color: (coverVisual.hostRoot && coverVisual.hostRoot.coverMode === "record") ? ThemeBackend.crust : (ThemeBackend.surface1 || "#45475a")
                border.width: discContainer.borderWidth
                border.color: discAndVisGroup.isPlaying ? (ThemeBackend.mauve || "#cba6f7") : (ThemeBackend.overlay0 || "#6c7086")
                Behavior on border.color { ColorAnimation { duration: 500 } }

                NumberAnimation on rotation {
                    from: 0; to: 360; duration: 25000
                    loops: Animation.Infinite
                    running: coverVisual.hostRoot ? ((coverVisual.hostRoot.active || (coverVisual.hostRoot.previewMode && coverVisual.hostRoot.visible)) && coverVisual.hostRoot.coverMode !== "image") : false
                    paused: running && !discAndVisGroup.isPlaying
                }

                Repeater {
                    model: (coverVisual.hostRoot && coverVisual.hostRoot.coverMode === "record") ? 10 : 0
                    Rectangle {
                        required property int index
                        anchors.centerIn: parent
                        width: parent.width * (.96 - index * .06); height: width; radius: width / 2
                        color: "transparent"; border.color: ThemeBackend.surface0
                    }
                }

                Item {
                    anchors.fill: parent
                    anchors.margins: (coverVisual.hostRoot && coverVisual.hostRoot.coverMode === "record") ? vinylBase.width * .3 : vinylBase.border.width

                    Rectangle {
                        id: maskRect
                        anchors.fill: parent
                        radius: (coverVisual.hostRoot && coverVisual.hostRoot.coverMode === "image") ? ThemeBackend.borderRadius : width / 2
                        visible: false
                        layer.enabled: true
                    }

                    Item {
                        id: artMaskedContainer
                        anchors.fill: parent
                        layer.enabled: true
                        layer.effect: MultiEffect { maskEnabled: true; maskSource: maskRect }

                        Item {
                            id: artCrossfader
                            anchors.fill: parent
                            property string artSource: (coverVisual.hostRoot && coverVisual.hostRoot.coverMode !== "image" && coverVisual.hostRoot.activeArtUrl) ? (coverVisual.hostRoot.activeArtUrl.startsWith("file://") || coverVisual.hostRoot.activeArtUrl.startsWith("http") ? coverVisual.hostRoot.activeArtUrl : "file://" + coverVisual.hostRoot.activeArtUrl) : ""
                            property bool showingA: true

                            Image {
                                id: artImgA
                                anchors.fill: parent
                                fillMode: Image.PreserveAspectCrop
                                opacity: artCrossfader.showingA && status === Image.Ready ? 1.0 : 0.0
                                Behavior on opacity { NumberAnimation { duration: 650; easing.type: Easing.InOutQuad } }
                            }

                            Image {
                                id: artImgB
                                anchors.fill: parent
                                fillMode: Image.PreserveAspectCrop
                                opacity: !artCrossfader.showingA && status === Image.Ready ? 1.0 : 0.0
                                Behavior on opacity { NumberAnimation { duration: 650; easing.type: Easing.InOutQuad } }
                            }

                            onArtSourceChanged: {
                                if (!artSource) { artImgA.source = ""; artImgB.source = ""; return; }
                                if (showingA) { artImgB.source = artSource; showingA = false; }
                                else { artImgA.source = artSource; showingA = true; }
                            }

                            Component.onCompleted: {
                                if (artSource) { artImgA.source = artSource; showingA = true; }
                            }
                        }
                    }

                    Rectangle {
                        id: fallbackPlaceholder
                        anchors.fill: parent
                        radius: width / 2
                        color: ThemeBackend.mantle || "#1e1e2e"
                        opacity: (coverVisual.hostRoot && coverVisual.hostRoot.hasTargetPlayer && coverVisual.hostRoot.activeArtUrl) ? 0.0 : 1.0
                        Behavior on opacity { NumberAnimation { duration: 400 } }
                        Text {
                            anchors.centerIn: parent
                            text: "󰝚"
                            font.pixelSize: parent.width * 0.26
                            color: ThemeBackend.overlay1 || "#7f849c"
                        }
                    }

                    Rectangle {
                        id: discTinter
                        visible: coverVisual.hostRoot ? (coverVisual.hostRoot.coverMode === "original") : false
                        anchors.fill: parent
                        radius: width / 2
                        color: {
                            let m = ThemeBackend.mauve || Qt.rgba(0.8, 0.6, 0.9, 1);
                            return Qt.rgba(m.r, m.g, m.b, 0.08 + (discAndVisGroup.kickLvl * 0.08));
                        }
                        opacity: (coverVisual.hostRoot && coverVisual.hostRoot.hasTargetPlayer && coverVisual.hostRoot.activeArtUrl) ? 1.0 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 600 } }
                    }

                    Repeater {
                        model: (coverVisual.hostRoot && coverVisual.hostRoot.coverMode === "original") ? [0.92, 0.84, 0.76, 0.68, 0.60, 0.52, 0.44] : []
                        delegate: Rectangle {
                            anchors.centerIn: parent
                            width: parent.width * modelData
                            height: width
                            radius: width / 2
                            color: "transparent"
                            border.color: index % 2 === 0 ? "#ffffff" : "#000000"
                            border.width: 1
                            opacity: (index % 2 === 0 ? 0.035 : 0.06) + (discAndVisGroup.bassLvl * 0.02)
                            antialiasing: true
                        }
                    }

                    Rectangle {
                        visible: coverVisual.hostRoot ? (coverVisual.hostRoot.coverMode === "original") : false
                        anchors.centerIn: parent
                        width: parent.width * 0.28
                        height: width
                        radius: width / 2
                        color: ThemeBackend.crust || "#11111b"
                        opacity: 0.96
                        scale: 1.0 + (discAndVisGroup.kickLvl * 0.0135)
                        border.width: 1.5
                        border.color: {
                            let m = ThemeBackend.mauve || Qt.rgba(0.8, 0.6, 0.9, 1);
                            return Qt.rgba(m.r, m.g, m.b, 0.45 + (discAndVisGroup.kickLvl * 0.4));
                        }
                        Behavior on scale { SpringAnimation { spring: 6.0; damping: 0.32; mass: 0.5 } }

                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width * 0.68
                            height: width
                            radius: width / 2
                            color: ThemeBackend.surface2 || "#585b70"
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, 0.18)

                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width * 0.38
                                height: width
                                radius: width / 2
                                color: "#0d0e15"
                            }
                        }
                    }
                }
            }
        }
    }

    RecordTonearm {
        objectName: "music-record-tonearm"
        anchors.fill: parent
        visible: coverVisual.hostRoot ? (coverVisual.hostRoot.coverMode === "record") : false
    }
}
