import QtQuick
import QtQuick.Shapes
import "RadarMath.js" as RadarMath

Item {
    id: worldGargantuaHost
    property var hostView: null

    visible: hostView ? (hostView.showBlackHole && hostView.blackHoleCenterMode && hostView.bhReveal > 0.01 && (hostView.bhPowerScale > 0.004 || hostView.bhShockVisible || hostView.burstFlashVisible)) : false
    x: 0; y: 0
    width: 1; height: 1
    z: 0.5

    // Power-on charge streams
    ShaderEffect {
        id: chargeFx
        width: 1400; height: 1400
        x: -width * 0.5; y: -height * 0.5
        z: 3
        visible: worldGargantuaHost.hostView ? (worldGargantuaHost.hostView.charging && worldGargantuaHost.hostView.winVisible && worldGargantuaHost.hostView.chargeLevel > 0.001) : false
        property vector2d itemSize: Qt.vector2d(width, height)
        property real rimR: 150.0 * (worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhPowerScale : 1)
        property real farR: 150.0 * (worldGargantuaHost.hostView ? worldGargantuaHost.hostView.chargeTo : 1) * 4.2
        property real level: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.chargeLevel : 0
        property real time: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.chargeTime : 0
        property real head: Math.min(1.0, (worldGargantuaHost.hostView ? worldGargantuaHost.hostView.chargeTime : 0) / 1.6)
        property real colorMode: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhColorMode : 0
        property real tiltRad: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhTiltRad : 0
        fragmentShader: Qt.resolvedUrl("shaders/bh_charge_streams.frag.qsb")
    }

    // Legacy Gargantua Shader
    ShaderEffect {
        visible: worldGargantuaHost.visible && worldGargantuaHost.hostView && !worldGargantuaHost.hostView.useUnifiedBlackHole && worldGargantuaHost.hostView.bhPowerScale > 0.004
        width: 500; height: 500
        x: -width * 0.5; y: -height * 0.5
        scale: worldGargantuaHost.hostView ? ((860.0 / 500.0) * (0.55 + 0.45 * worldGargantuaHost.hostView.bhReveal) * (1.0 + worldGargantuaHost.hostView.bhFlareProg * 0.09) * worldGargantuaHost.hostView.bhPowerScale) : 1
        opacity: worldGargantuaHost.hostView ? (0.90 * worldGargantuaHost.hostView.bhReveal * RadarMath.clamp(worldGargantuaHost.hostView.bhPowerScale * 2.4, 0.0, 1.0)) : 0
        smooth: true
        property real time: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhTime : 0
        property real pulse: worldGargantuaHost.hostView ? (worldGargantuaHost.hostView.bhFlareProg * 1.65 + worldGargantuaHost.hostView.bhPowerPulse + (worldGargantuaHost.hostView.phase === "suckToCore" ? worldGargantuaHost.hostView.suckProg * 0.9 : 0.0)) : 0
        property real vortex: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhPowerVortex : 0
        fragmentShader: Qt.resolvedUrl("shaders/gargantua_blackhole.frag.qsb")
    }

    // Unified Gravitational-Lensing Shader
    ShaderEffect {
        visible: worldGargantuaHost.visible && worldGargantuaHost.hostView && worldGargantuaHost.hostView.useUnifiedBlackHole && worldGargantuaHost.hostView.bhPowerScale > 0.004
        width: 600; height: 420
        x: -width * 0.5; y: -height * 0.5
        scale: worldGargantuaHost.hostView ? ((1060.0 / 600.0) * (0.55 + 0.45 * worldGargantuaHost.hostView.bhReveal) * (1.0 + worldGargantuaHost.hostView.bhFlareProg * 0.09) * worldGargantuaHost.hostView.bhPowerScale) : 1
        opacity: worldGargantuaHost.hostView ? (0.96 * worldGargantuaHost.hostView.bhReveal * RadarMath.clamp(worldGargantuaHost.hostView.bhPowerScale * 2.4, 0.0, 1.0)) : 0
        smooth: true
        property real time: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhTime : 0
        property real pulse: worldGargantuaHost.hostView ? (worldGargantuaHost.hostView.bhFlareProg * 1.65 + worldGargantuaHost.hostView.bhPowerPulse + (worldGargantuaHost.hostView.phase === "suckToCore" ? worldGargantuaHost.hostView.suckProg * 0.9 : 0.0)) : 0
        property real vortex: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhPowerVortex : 0
        property real colorMode: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhColorMode : 0
        property real tiltRad: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhTiltRad : 0
        fragmentShader: Qt.resolvedUrl("shaders/gargantua_unified.frag.qsb")
    }

    // Static-baked close golden orbit track ring
    Shape {
        visible: worldGargantuaHost.visible && worldGargantuaHost.hostView && worldGargantuaHost.hostView.webReveal > 0.01 && worldGargantuaHost.hostView.galaxySuckOpacity > 0.01
        x: worldGargantuaHost.hostView ? -worldGargantuaHost.hostView.svgOrigin : 0
        y: worldGargantuaHost.hostView ? -worldGargantuaHost.hostView.svgOrigin : 0
        width: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.svgOrigin * 2 : 0
        height: width
        scale: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.galaxySuckScale : 1
        opacity: worldGargantuaHost.hostView ? (worldGargantuaHost.hostView.webReveal * worldGargantuaHost.hostView.galaxySuckOpacity * (1.0 - worldGargantuaHost.hostView.isolateProg * 0.65)) : 0
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 1.45
            strokeStyle: ShapePath.DashLine
            dashPattern: [5, 7]
            strokeColor: Qt.rgba(1.0, 0.90, 0.68, 0.24 + (worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhFlareProg * 0.26 : 0))
            fillColor: "transparent"
            PathSvg { path: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhOrbitRingSvg : "" }
        }
    }

    // Golden accretion shockwave ring
    Rectangle {
        visible: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhShockVisible : false
        x: -width * 0.5; y: -height * 0.5
        width: (88 + (worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhShockProg : 0) * 330) * 2
        height: width; radius: width * 0.5
        color: "transparent"
        border.width: Math.max(1.2, 4.2 - (worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhShockProg : 0) * 2.4)
        border.color: Qt.rgba(1.0, 0.92, 0.72, (1.0 - (worldGargantuaHost.hostView ? worldGargantuaHost.hostView.bhShockProg : 0)) * 0.80)
    }

    // Supernova Big-Bang Detonation Core Flash + Expanding Thunderclap Shockwaves
    Rectangle {
        visible: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.burstFlashVisible : false
        x: -width * 0.5; y: -height * 0.5
        width: 180 + (worldGargantuaHost.hostView ? worldGargantuaHost.hostView.burstFlashProg : 0) * 1350
        height: width; radius: width * 0.5
        opacity: Math.pow(1.0 - (worldGargantuaHost.hostView ? worldGargantuaHost.hostView.burstFlashProg : 0), 2.2) * 0.92
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#ffffff" }
            GradientStop { position: 0.28; color: Qt.rgba(1.0, 0.95, 0.80, 0.85) }
            GradientStop { position: 0.62; color: Qt.rgba(0.96, 0.74, 0.36, 0.28) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    Rectangle {
        visible: worldGargantuaHost.hostView ? worldGargantuaHost.hostView.burstFlashVisible : false
        x: -width * 0.5; y: -height * 0.5
        width: (110 + (worldGargantuaHost.hostView ? worldGargantuaHost.hostView.burstFlashProg : 0) * 880) * 2
        height: width; radius: width * 0.5
        color: "transparent"
        border.width: Math.max(1.4, 7.5 * (1.0 - (worldGargantuaHost.hostView ? worldGargantuaHost.hostView.burstFlashProg : 0)))
        border.color: Qt.rgba(1.0, 0.96, 0.84, Math.pow(1.0 - (worldGargantuaHost.hostView ? worldGargantuaHost.hostView.burstFlashProg : 0), 1.35) * 0.95)
    }
}
