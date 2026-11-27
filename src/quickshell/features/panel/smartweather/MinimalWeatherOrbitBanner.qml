import QtQuick
import QtQuick.Effects
import "../../../"

// Minimal Weather Page 2 Orbital Horizon Banner:
// Low-angle realistic Earth horizon + Sun/Moon horizontal pan.
// Clean space presentation: NO red GPS beacon, NO moonlight wash, dark night Earth with real geographic city lights & zero orange rim.
Rectangle {
    id: orbitBanner

    property real solarHour: 12.0
    property real camYawOffset: -0.96
    property real locLat: 13.75
    property real locLon: 100.50
    property string headerTag: "Daylight"
    property string tempBadge: "--°"
    property bool active: true

    property real dragBias: 0.0
    property real smoothYaw: camYawOffset + dragBias
    Behavior on smoothYaw { SpringAnimation { spring: 3.8; damping: 0.64 } }

    property real vfxTime: 0
    FrameAnimation {
        running: orbitBanner.visible && orbitBanner.active
        onTriggered: orbitBanner.vfxTime += Math.min(0.033, Math.max(0.004, frameTime))
    }

    radius: 20
    color: "#050812"
    border.width: 1
    border.color: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.55)
    clip: true

    Image { id: texDayImg;   source: "file://" + Caching.anserinDir + "/assets/weather/earth_day.jpg";   visible: false; smooth: true; asynchronous: true }
    Image { id: texNightImg; source: "file://" + Caching.anserinDir + "/assets/weather/earth_night.jpg"; visible: false; smooth: true; asynchronous: true }
    Image { id: texMoonImg;  source: "file://" + Caching.anserinDir + "/assets/weather/moon_surface.jpg"; visible: false; smooth: true; asynchronous: true }
    Image { id: texMaskImg;  source: "file://" + Caching.anserinDir + "/assets/weather/earth_masks.jpg";  visible: false; smooth: true; asynchronous: true }

    Rectangle {
        id: orbitMask
        anchors.fill: parent
        radius: orbitBanner.radius
        visible: false
        layer.enabled: true
    }

    ShaderEffect {
        anchors.fill: parent
        visible: orbitBanner.visible
            && texDayImg.status === Image.Ready
            && texNightImg.status === Image.Ready
            && texMoonImg.status === Image.Ready
            && texMaskImg.status === Image.Ready
        fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/vfx/earth_space.frag.qsb"
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: orbitMask
        }

        property color accentColor: ThemeBackend.mauve
        property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
        property real time: orbitBanner.vfxTime
        property real solarHour: orbitBanner.solarHour
        property real camYawOffset: orbitBanner.smoothYaw
        property real locLat: orbitBanner.locLat
        property real locLon: orbitBanner.locLon
        property variant texDay: texDayImg
        property variant texNight: texNightImg
        property variant texMoon: texMoonImg
        property variant texMasks: texMaskImg
    }

    // Interactive horizontal orbital pan gesture
    MouseArea {
        anchors.fill: parent
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property real startX: 0
        property real baseBias: 0
        onPressed: (m) => { startX = m.x; baseBias = orbitBanner.dragBias; }
        onPositionChanged: (m) => {
            if (!pressed) return;
            const delta = (m.x - startX) / Math.max(1, width) * 1.6;
            orbitBanner.dragBias = Math.max(-1.0, Math.min(1.0, baseBias - delta));
        }
        onDoubleClicked: orbitBanner.dragBias = 0.0
    }

    // Minimal clean HUD badge (top-left)
    Rectangle {
        anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 12
        height: 26; width: badgeRow.implicitWidth + 18; radius: 13
        color: Qt.rgba(0.04, 0.06, 0.12, 0.62)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.14)
        Row {
            id: badgeRow; anchors.centerIn: parent; spacing: 8
            Text { text: orbitBanner.headerTag; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold; color: "#eef4ff" }
            Text { text: orbitBanner.tempBadge; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: ThemeBackend.mauve }
        }
    }
}
