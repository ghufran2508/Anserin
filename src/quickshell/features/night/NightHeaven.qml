import QtQuick
import "NightHours.js" as Hours
import "../../"
import "."

// The sky behind the Weather page: the light of the hour, its clouds, what falls, the lightning. It fills `frame` (in the
// page's own coordinates), or floats as a soft oval when there is none. What it is asked for, it comes to slowly.
Item {
    id: root
    property rect frame: Qt.rect(0, 0, 0, 0)
    property var corners: [0, 0, 0, 0]
    property bool running: false
    property real hour: 12               // of Hours' day
    property string sky: "clear"
    readonly property bool framed: frame.width > 0
    readonly property bool exposedLeft: framed && (corners[0] > 0 || corners[3] > 0)
    readonly property bool exposedRight: framed && (corners[1] > 0 || corners[2] > 0)
    readonly property bool exposedTop: exposedLeft || exposedRight
    readonly property vector4d edgeMask: Qt.vector4d(
        exposedLeft ? 58 : 0,
        exposedTop ? 62 : 0,
        exposedRight ? 58 : 0,
        exposedTop ? 10 : 0
    )
    readonly property bool storming: sky === "storm"
    readonly property bool snowing: sky === "snow"
    x: framed ? frame.x : -152; y: framed ? frame.y : -150
    width: framed ? frame.width : 732; height: framed ? frame.height : 620

    readonly property var kinds: ({ clear: [0, 0, 0, 0], cloudy: [0.42, 0, 0, 0], overcast: [0.85, 0, 0, 0], mist: [0.85, 0, 0, 0], rain: [0.95, 1, 0, 0], storm: [1, 1, 1, 0], snow: [0.8, 0, 0, 1] })
    property real at: hour
    property real cloud: 0
    property real rain: 0
    property real storm: 0
    property real snow: 0
    property real flash: 0
    property real since: 99              // seconds since the last bolt
    property real next: 1.5
    property vector2d bolt: Qt.vector2d(300, 1)
    Component.onCompleted: { at = hour; const k = kinds[sky] || kinds.clear; cloud = k[0]; rain = k[1]; storm = k[2]; snow = k[3]; }
    function strike(px) { since = 0; next = 3.2 + Math.random() * 5.2; bolt = Qt.vector2d(px, Math.random() * 60); }
    function tick(dt) {
        const k = kinds[sky] || kinds.clear, d = ((hour - at + 36) % 24) - 12;
        at = Math.abs(d) < 0.01 ? hour : (at + d * Math.min(1, dt * 5) + 24) % 24;
        cloud += (k[0] - cloud) * Math.min(1, dt * 3); rain += (k[1] - rain) * Math.min(1, dt * 3);
        storm += (k[2] - storm) * Math.min(1, dt * 2); snow += (k[3] - snow) * Math.min(1, dt * 1.4);
        since += dt;
        if (storm > 0.5 && since > next) strike(width * (0.26 + Math.random() * 0.58));
        const s = since;
        flash = s > 1.3 ? 0 : Math.max(0, s < 0.07 ? 1 : s < 0.13 ? 0.22 : s < 0.19 ? 0.95 : s < 0.25 ? 0.4 : s < 0.30 ? 0.7 : 0.7 * Math.exp(-(s - 0.30) * 4.6) - 0.01);
    }
    // one dome for the day and one for the night: where the sun or the moon stands on it, in the page's coordinates
    function dome(k) {
        const u = 1 - k, b = (a, c, d, e) => u * u * u * a + 3 * u * u * k * c + 3 * u * k * k * d + k * k * k * e;
        return Qt.point(b(4, 60, 364, 424), b(236, -36, -36, 236));
    }
    readonly property var acc: [Night.accent.r, Night.accent.g, Night.accent.b]
    function dull(c, k) {
        const wet = Math.max(rain, snow * 0.75), g = wet * 0.65 + cloud * 0.12, m = (c[0] + c[1] + c[2]) / 3 * k, x = Hours.dim(Hours.mix(c, [m, m, m], g), 1 - storm * 0.42);
        return Qt.rgba(x[0], x[1], x[2], 1);
    }
    readonly property bool day: Hours.isDay(at)
    readonly property point star: dome(Hours.along(at))
    readonly property color lowColor: dull(Hours.low(at, acc), snow > 0.5 ? 0.9 : 0.6)

    NightPicture {
        width: parent.width; height: Math.min(620, parent.height)
        quality: 0.78; beat: 16
        running: root.running
        onTicked: (dt) => { root.tick(dt); air.time += dt; }
        ShaderEffect {
            id: air
            readonly property var s: Hours.light(root.at, root.acc)
            property vector2d size: Qt.vector2d(width, height)
            property color accent: Night.accent
            property real time: 0
            property vector2d uBolt: root.bolt
            property vector2d uS: Qt.vector2d(root.star.x - root.x, root.star.y - root.y)
            property color uTop: root.dull(Hours.top(root.at), 0.75)
            property color uLow: root.lowColor
            property color uSun: Qt.rgba(s[0] * (root.day ? 1 : 0.8), s[1] * (root.day ? 1 : 0.8), s[2] * (root.day ? 1 : 0.8), 1)
            property vector4d uRound: Qt.vector4d(root.corners[0], root.corners[1], root.corners[2], root.corners[3])
            property vector4d uEdge: root.edgeMask
            property real uCloud: root.cloud
            property real uRain: root.rain
            property real uDay: root.day ? 1 : 0
            property real uNight: root.at > 19.5 || root.at < 5 ? 1 : 0
            property real uOval: root.framed ? 0 : 1
            property real uStorm: root.storm
            property real uFlash: root.flash
            property real uFade: height
            fragmentShader: Night.shaders + "heaven.frag.qsb"
        }
    }
    NightPicture {
        anchors.fill: parent
        quality: 0.9
        visible: root.rain > 0.01 || root.snow > 0.01
        running: root.running
        onTicked: (dt) => fall.time += dt
        ShaderEffect {
            id: fall
            property vector2d size: Qt.vector2d(width, height)
            property color accent: Night.accent
            property real time: 0
            property color uLow: root.lowColor
            property vector4d uRound: Qt.vector4d(root.corners[0], root.corners[1], root.corners[2], root.corners[3])
            property vector4d uEdge: root.edgeMask
            property real uRain: root.rain
            property real uSnow: root.snow
            property real uStorm: root.storm
            property real uFlash: root.flash
            property real uDry: root.framed ? 600 : 480
            property real uOval: root.framed ? 0 : 1
            fragmentShader: Night.shaders + "falling.frag.qsb"
        }
    }
}
