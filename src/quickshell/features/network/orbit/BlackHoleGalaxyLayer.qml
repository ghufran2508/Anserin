import QtQuick
import QtQuick.Shapes

Item {
    id: rotatingGalaxy
    property var hostView: null

    readonly property alias cometArcRepeater: cometArcRepeater
    readonly property alias lightningFlashRepeater: lightningFlashRepeater
    readonly property alias starPoolRepeater: starPoolRepeater
    readonly property alias streakPoolRepeater: streakPoolRepeater
    readonly property alias packetPoolRepeater: packetPoolRepeater
    readonly property alias flashPoolRepeater: flashPoolRepeater

    x: 0; y: 0
    width: 1; height: 1
    z: 2
    rotation: hostView ? hostView.galaxyAngle : 0
    scale: hostView ? ((0.72 + 0.28 * hostView.webReveal) * hostView.galaxySuckScale) : 1
    opacity: hostView ? hostView.galaxySuckOpacity : 0
    visible: hostView ? (hostView.webReveal > 0.01 && hostView.galaxySuckOpacity > 0.01) : false

    // Baked Volumetric Storm Gas & Smoke Clouds (Back/Mid layer + 160x160 Sheet-Lightning sprite baker)
    Loader {
        id: stormGasBackLoader
        active: rotatingGalaxy.hostView ? rotatingGalaxy.hostView.stormGasMode : false
        visible: active
        z: 1
        sourceComponent: Item {
            id: gasBackRoot
            readonly property alias sheetFlashSource: sheetFlashTex
            function rebake() {
                gasBackTex.scheduleUpdate();
                sheetFlashTex.scheduleUpdate();
            }
            Component.onCompleted: Qt.callLater(rebake)
            Connections {
                target: rotatingGalaxy.hostView
                function onIsFullscreenChanged() { Qt.callLater(gasBackRoot.rebake); }
                function onActiveChanged() { if (rotatingGalaxy.hostView && rotatingGalaxy.hostView.active) Qt.callLater(gasBackRoot.rebake); }
                function onEntranceReadyChanged() { if (rotatingGalaxy.hostView && rotatingGalaxy.hostView.entranceReady) Qt.callLater(gasBackRoot.rebake); }
            }
            ShaderEffect {
                id: gasBackBake
                width: 1024; height: 1024
                property real layerMode: 0.0
                property vector2d res: Qt.vector2d(width, height)
                fragmentShader: Qt.resolvedUrl("shaders/storm_gas_cloud.frag.qsb")
            }
            ShaderEffect {
                id: sheetFlashBake
                width: 160; height: 160
                fragmentShader: Qt.resolvedUrl("shaders/sheet_lightning_bake.frag.qsb")
            }
            ShaderEffectSource {
                id: sheetFlashTex
                sourceItem: sheetFlashBake
                textureSize: Qt.size(160, 160)
                hideSource: true
                live: false
                smooth: true
                visible: false
            }
            ShaderEffectSource {
                id: gasBackTex
                sourceItem: gasBackBake
                textureSize: Qt.size(1024, 1024)
                hideSource: true
                live: false
                smooth: true
                width: 2460; height: 2460
                x: -width * 0.5; y: -height * 0.5
                opacity: rotatingGalaxy.hostView ? (rotatingGalaxy.hostView.webReveal * (1.0 - rotatingGalaxy.hostView.isolateProg * 0.45)) : 0
            }
        }
    }

    // DEDICATED Static Background Constellation Web
    Shape {
        id: bgConstellationShape
        x: rotatingGalaxy.hostView ? -rotatingGalaxy.hostView.svgOrigin : 0
        y: rotatingGalaxy.hostView ? -rotatingGalaxy.hostView.svgOrigin : 0
        width: rotatingGalaxy.hostView ? rotatingGalaxy.hostView.svgOrigin * 2 : 0
        height: width
        z: 2
        opacity: rotatingGalaxy.hostView ? ((1.0 - rotatingGalaxy.hostView.isolateProg * 0.86) * rotatingGalaxy.hostView.webReveal) : 0
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: 1.35
            strokeColor: Qt.rgba(1.0, 1.0, 1.0, 0.14)
            fillColor: "transparent"
            PathSvg { path: (rotatingGalaxy.hostView && rotatingGalaxy.hostView.bgConstellationSvg) ? rotatingGalaxy.hostView.bgConstellationSvg : "M0,0" }
        }
    }

    // DEDICATED Highlighted Cluster Web
    Shape {
        visible: rotatingGalaxy.hostView ? (rotatingGalaxy.hostView.hlConstellationSvg !== "") : false
        x: rotatingGalaxy.hostView ? -rotatingGalaxy.hostView.svgOrigin : 0
        y: rotatingGalaxy.hostView ? -rotatingGalaxy.hostView.svgOrigin : 0
        width: rotatingGalaxy.hostView ? rotatingGalaxy.hostView.svgOrigin * 2 : 0
        height: width
        z: 2.2
        opacity: rotatingGalaxy.hostView ? rotatingGalaxy.hostView.webReveal : 0
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: 1.75
            strokeColor: Qt.rgba(1.0, 0.92, 0.76, (rotatingGalaxy.hostView && rotatingGalaxy.hostView.drawerOpen) ? 0.42 : 0.34)
            fillColor: "transparent"
            PathSvg { path: (rotatingGalaxy.hostView && rotatingGalaxy.hostView.hlConstellationSvg) ? rotatingGalaxy.hostView.hlConstellationSvg : "M0,0" }
        }
    }

    // 5 Static-Baked Rotating Outer Comet Arcs
    Repeater {
        id: cometArcRepeater
        model: rotatingGalaxy.hostView ? rotatingGalaxy.hostView.cometSpecs : []
        delegate: Item {
            id: cometItem
            required property var modelData
            required property int index
            property real arcSpin: modelData.startDeg
            x: 0; y: 0; width: 1; height: 1
            z: 2.5
            rotation: modelData.tilt
            opacity: rotatingGalaxy.hostView ? ((1.0 - rotatingGalaxy.hostView.isolateProg * 0.86) * rotatingGalaxy.hostView.webReveal) : 0

            Item {
                width: 1; height: 1
                rotation: cometItem.arcSpin

                Shape {
                    x: rotatingGalaxy.hostView ? -rotatingGalaxy.hostView.svgOrigin : 0
                    y: rotatingGalaxy.hostView ? -rotatingGalaxy.hostView.svgOrigin : 0
                    width: rotatingGalaxy.hostView ? rotatingGalaxy.hostView.svgOrigin * 2 : 0
                    height: width
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: 1.55
                        capStyle: ShapePath.RoundCap
                        strokeColor: Qt.rgba(1.0, 1.0, 1.0, 0.26)
                        fillColor: "transparent"
                        PathSvg { path: rotatingGalaxy.hostView ? rotatingGalaxy.hostView.buildCometArcSvg(cometItem.modelData.rx, cometItem.modelData.ry, cometItem.modelData.arcRad) : "M0,0" }
                    }
                }

                Rectangle {
                    x: cometItem.modelData.rx - width * 0.5
                    y: -height * 0.5
                    width: 6.0; height: 6.0; radius: 3.0
                    color: "#ffffff"
                }
            }
        }
    }

    // Photographic Cloudy Sheet-Lightning Flashes
    Repeater {
        id: lightningFlashRepeater
        model: (rotatingGalaxy.hostView && rotatingGalaxy.hostView.stormGasMode) ? rotatingGalaxy.hostView.lightningPoolCount : 0
        delegate: ShaderEffect {
            id: lFlashItem
            property bool isBig: false
            visible: false
            smooth: true
            z: 3.5

            property var spriteTex: stormGasBackLoader.item ? stormGasBackLoader.item.sheetFlashSource : null
            property color tintColor: lFlashItem.isBig
                ? Qt.rgba(1.0, 0.96, 0.88, 0.72)
                : Qt.rgba(0.95, 0.96, 1.0, 0.58)
            fragmentShader: Qt.resolvedUrl("shaders/sprite_tint.frag.qsb")
        }
    }

    // 420 GPU-Batched 2D Constellation Stars
    Repeater {
        id: starPoolRepeater
        model: rotatingGalaxy.hostView ? rotatingGalaxy.hostView.starPoolCount : 0
        delegate: Rectangle {
            property int a8: -1
            width: 2; height: 2; radius: width * 0.5
            color: "transparent"
            z: 4
        }
    }

    // Front Airy Smoke Wisps
    Loader {
        id: stormGasFrontLoader
        active: rotatingGalaxy.hostView ? rotatingGalaxy.hostView.stormGasMode : false
        visible: active
        z: 4.5
        sourceComponent: Item {
            id: gasFrontRoot
            function rebake() { gasFrontTex.scheduleUpdate(); }
            Component.onCompleted: Qt.callLater(rebake)
            Connections {
                target: rotatingGalaxy.hostView
                function onIsFullscreenChanged() { Qt.callLater(gasFrontRoot.rebake); }
                function onActiveChanged() { if (rotatingGalaxy.hostView && rotatingGalaxy.hostView.active) Qt.callLater(gasFrontRoot.rebake); }
                function onEntranceReadyChanged() { if (rotatingGalaxy.hostView && rotatingGalaxy.hostView.entranceReady) Qt.callLater(gasFrontRoot.rebake); }
            }
            ShaderEffect {
                id: gasFrontBake
                width: 960; height: 960
                property real layerMode: 1.0
                property vector2d res: Qt.vector2d(width, height)
                fragmentShader: Qt.resolvedUrl("shaders/storm_gas_cloud.frag.qsb")
            }
            ShaderEffectSource {
                id: gasFrontTex
                sourceItem: gasFrontBake
                textureSize: Qt.size(960, 960)
                hideSource: true
                live: false
                smooth: true
                width: 2460; height: 2460
                x: -width * 0.5; y: -height * 0.5
                opacity: rotatingGalaxy.hostView ? (rotatingGalaxy.hostView.webReveal * (1.0 - rotatingGalaxy.hostView.isolateProg * 0.55)) : 0
            }
        }
    }

    // 48 Kinetic Light-Streaks
    Repeater {
        id: streakPoolRepeater
        model: rotatingGalaxy.hostView ? rotatingGalaxy.hostView.streakPoolCount : 0
        delegate: Rectangle {
            id: streakRect
            property bool isGold: false
            property bool reverseGrad: false
            visible: false
            height: 2.1
            radius: height * 0.5
            transformOrigin: Item.Left
            z: 5
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop {
                    position: 0.0
                    color: streakRect.reverseGrad
                        ? (streakRect.isGold ? Qt.rgba(1.0, 0.94, 0.78, 0.85) : Qt.rgba(1.0, 1.0, 1.0, 0.82))
                        : "transparent"
                }
                GradientStop {
                    position: 0.50
                    color: streakRect.isGold ? Qt.rgba(0.95, 0.78, 0.48, 0.42) : Qt.rgba(0.90, 0.94, 1.0, 0.36)
                }
                GradientStop {
                    position: 1.0
                    color: streakRect.reverseGrad
                        ? "transparent"
                        : (streakRect.isGold ? Qt.rgba(1.0, 0.94, 0.78, 0.85) : Qt.rgba(1.0, 1.0, 1.0, 0.82))
                }
            }
        }
    }

    // 96 Lively Glowing Network Light-Packets
    Repeater {
        id: packetPoolRepeater
        model: rotatingGalaxy.hostView ? rotatingGalaxy.hostView.packetPoolCount : 0
        delegate: Rectangle {
            property bool isGold: false
            property int a8: -1
            visible: false
            width: 3.6; height: 3.6; radius: width * 0.5
            color: "transparent"
            z: 6
        }
    }

    // 36 Arrival Star-Flashes
    Repeater {
        id: flashPoolRepeater
        model: rotatingGalaxy.hostView ? rotatingGalaxy.hostView.flashPoolCount : 0
        delegate: Rectangle {
            property bool isGold: false
            property int a8: -1
            visible: false
            width: 8; height: 8; radius: width * 0.5
            color: "transparent"
            z: 6
        }
    }
}
