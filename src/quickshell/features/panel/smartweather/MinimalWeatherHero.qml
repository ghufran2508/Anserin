import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Shapes
import "../../../"
import "../../../ui/expressive"
import "."

// Minimal Weather's sky, at the top of the page. Ground: the Smart Weather sky (SmartSkyBackdrop: the hour's colours, the
// weather, wind, stars) drawn by smart_sky_occluded.frag so the Sun's glow never leaks through the mountains, the
// Sun or Moon (celestial_body.frag), rays, lit clouds and faint night aurora behind the crests
// (sky_occlusion_rays.frag), the mountains in front (MinimalWeatherMountains), then rain, snow and storm flashes.
// The flight up (ascentT 0 -> 1): the mountains sink away below, speed streaks pass, and the camera pulls back to the
// Earth seen from orbit over the user's place (earth_ascent.frag), with the real Sun direction and Moon phase.
// A click anywhere toggles between the two. Nothing here runs while the page is hidden.
Item {
    id: vp
    required property var page
    property real ascentT: 0.0          // 0.0 = Ground, 1.0 = Space Orbit
    signal toggleSpace()
    signal switchGroundView(int idx)

    function animateWeatherTransition() {
        smartSky.animateNextChange();
    }

    readonly property real normH: ((page.skyHour % 24) + 24) % 24
    readonly property real sunAng: ((normH - 6.0) / 24.0) * Math.PI * 2.0
    readonly property real golden: Math.exp(-Math.pow((Math.sin(sunAng) - 0.04) / 0.24, 2.0))
    readonly property real bodyNormX: smartSky.bodyX / Math.max(1, width)
    readonly property real bodyNormY: smartSky.bodyY / Math.max(1, height)
    // How much light the visible body sends: full for the Sun, the Moon by its lit fraction (new moon ~ dark)
    readonly property real bodyLightPower: smartSky.sunUp ? 1.0 : (0.08 + 0.92 * Math.pow(smartSky.moonLit, 1.3))

    // Smooth camera ascent phases
    readonly property real groundFade: Math.max(0.0, Math.min(1.0, 1.0 - ascentT * 1.45))
    readonly property real spaceFade: Math.max(0.0, Math.min(1.0, (ascentT - 0.16) / 0.56))
    readonly property real streakFade: Math.sin(Math.PI * Math.max(0.0, Math.min(1.0, ascentT)))

    // ---- Real NOAA Sun & Moon Phase for Orbital Camera ----
    readonly property var sunOrbit: {
        const d = page.forecastWhen instanceof Date ? page.forecastWhen : new Date();
        const start = Date.UTC(d.getUTCFullYear(), 0, 0);
        const doy = (d.getTime() - start) / 86400000;
        const g = 2 * Math.PI / 365.0 * (doy - 1);
        const decl = 0.006918 - 0.399912 * Math.cos(g) + 0.070257 * Math.sin(g) - 0.006758 * Math.cos(2 * g)
                   + 0.000907 * Math.sin(2 * g) - 0.002697 * Math.cos(3 * g) + 0.00148 * Math.sin(3 * g);
        const eqt = 229.18 * (0.000075 + 0.001868 * Math.cos(g) - 0.032077 * Math.sin(g)
                   - 0.014615 * Math.cos(2 * g) - 0.040849 * Math.sin(2 * g));
        const utcMin = d.getUTCHours() * 60 + d.getUTCMinutes();
        const subLon = (720 - utcMin - eqt) / 4 * Math.PI / 180;
        const dir = Qt.vector3d(Math.cos(decl) * Math.sin(subLon), Math.sin(decl), Math.cos(decl) * Math.cos(subLon));
        const la = page.locLat * Math.PI / 180, lo = page.locLon * Math.PI / 180;
        const up = Qt.vector3d(Math.cos(la) * Math.sin(lo), Math.sin(la), Math.cos(la) * Math.cos(lo));
        const alt = Math.asin(Math.max(-1, Math.min(1, dir.x * up.x + dir.y * up.y + dir.z * up.z))) * 180 / Math.PI;
        return { dir: dir, altitude: alt };
    }
    readonly property real orbitMoonPhase: {
        const d = page.forecastWhen instanceof Date ? page.forecastWhen : new Date();
        const age = (d.getTime() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000;
        const p = (age / 29.530588853) % 1;
        return p < 0 ? p + 1 : p;
    }
    property real smoothYaw: page.forecastYaw
    Behavior on smoothYaw { SpringAnimation { spring: 3.8; damping: 0.64 } }

    // Earth orbital textures from real shell assets
    Image { id: texDayImg;   source: "file://" + Caching.anserinDir + "/assets/weather/earth_day.jpg";   visible: false; smooth: true; asynchronous: true }
    Image { id: texNightImg; source: "file://" + Caching.anserinDir + "/assets/weather/earth_night.jpg"; visible: false; smooth: true; asynchronous: true }
    Image { id: texMoonImg;  source: "file://" + Caching.anserinDir + "/assets/weather/moon_surface.jpg"; visible: false; smooth: true; mipmap: true; asynchronous: true }
    Image { id: texMaskImg;  source: "file://" + Caching.anserinDir + "/assets/weather/earth_masks.jpg";  visible: false; smooth: true; asynchronous: true }

    Rectangle {
        id: vpMask
        anchors.fill: parent
        radius: 20
        visible: false
        layer.enabled: true
    }

    // Master Clipped Viewport Stage
    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: vpMask }

        Rectangle { anchors.fill: parent; color: "#050814" }

        // ════════════════ 1. GROUND ATMOSPHERE + MOUNTAINS (lifts off smoothly) ════════════════
        Item {
            id: groundScene
            anchors.fill: parent
            visible: vp.groundFade > 0.005
            opacity: vp.groundFade

            // Layer 1A-0: Physically-Occluded Smart Sky Backdrop Shader (blocks radial sun bloom behind mountain peaks!)
            ShaderEffect {
                anchors.fill: parent
                visible: groundScene.visible
                fragmentShader: Qt.resolvedUrl("shaders/smart_sky_occluded.frag.qsb")

                property vector2d res: Qt.vector2d(Math.max(1, width), Math.max(1, height))
                property real time: smartSky.time
                property real cloudDrift: smartSky.cloudDrift
                property color skyTop: smartSky.skyTopCol
                property color skyMid: smartSky.skyMidCol
                property color skyLow: smartSky.skyLowCol
                property color groundCol: smartSky.groundCol
                property color bodyCol: Qt.rgba(smartSky.activeBodyColor.r, smartSky.activeBodyColor.g, smartSky.activeBodyColor.b, smartSky.bodyShow)
                property vector2d bodyPos: Qt.vector2d(vp.bodyNormX, vp.bodyNormY)
                property real horizonY: smartSky.horizonFrac
                property real daylight: smartSky.light
                property real sunUp: smartSky.sunUp ? 1.0 : 0.0
                property real cloudCover: smartSky.cloudAmt
                property real cloudTone: smartSky.cloudToneAmt
                property real mistAmt: smartSky.mistAmt
                property real flashAmt: smartSky.flash
                property real glowPower: vp.bodyLightPower
            }

            // Layer 1A: Real Smart Weather Sky Engine (24h palette, 7 conditions, wind, stars, celestial arc, sun & real synodic moon)
            // Its un-occluded background shader is hidden in onCompleted so smart_sky_occluded.frag.qsb handles physical mountain occlusion!
            SmartSkyBackdrop {
                id: smartSky
                anchors.fill: parent
                hour: vp.page.skyHour
                date: vp.page.nowDate
                condition: vp.page.activeCondition
                wind: vp.page.activeWind
                horizonFrac: 0.72
                cornerRadius: 0
                showArc: vp.page.showArc
                arcAccent: vp.page.cAccent
                useAccentArc: false
                running: vp.visible && vp.page.running && vp.groundFade > 0.01
                Component.onCompleted: {
                    for (let i = 0; i < children.length; i++) {
                        const c = children[i];
                        if (c && c.fragmentShader !== undefined) { c.visible = false; continue; }
                        // Flat sun/moon discs live in the horizon-clipped child; celestial_body.frag draws them instead
                        if (c && c.clip === true) {
                            for (let j = 0; j < c.children.length; j++) {
                                const b = c.children[j];
                                if (b && (b.baseR !== undefined || b.waxing !== undefined)) b.visible = false;
                            }
                        }
                    }
                }
            }

            // Layer 1A-2: Realistic Sun / Moon (limb darkening, real lunar map + phase, earthshine, aureole)
            ShaderEffect {
                anchors.fill: parent
                visible: groundScene.visible && texMoonImg.status === Image.Ready
                blending: true
                fragmentShader: Qt.resolvedUrl("shaders/celestial_body.frag.qsb")

                property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
                property vector2d bodyPos: Qt.vector2d(vp.bodyNormX, vp.bodyNormY)
                property real bodyR: 13.0
                property real horizonY: smartSky.horizonFrac
                property real sunUp: smartSky.sunUp ? 1.0 : 0.0
                property real lowFactor: smartSky.lowFactor
                property real moonPhase: smartSky.phaseDrawn
                property real bodyVis: smartSky.bodyShow
                property real cloudCover: smartSky.cloudAmt
                property real cloudTone: smartSky.cloudToneAmt
                property real time: smartSky.time
                property variant texMoon: texMoonImg
            }

            // Layer 1B: Physically-Occluded Volumetric Rays, Sunlit Clouds & Night Aurora (STRICTLY BEHIND MOUNTAINS!)
            ShaderEffect {
                anchors.fill: parent
                visible: groundScene.visible
                blending: true
                fragmentShader: Qt.resolvedUrl("shaders/sky_occlusion_rays.frag.qsb")

                property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
                property real time: smartSky.time
                property real cloudDrift: smartSky.cloudDrift
                property real daylight: smartSky.light
                property real golden: vp.golden
                property real cloudAmt: smartSky.cloudAmt
                property real cloudTone: smartSky.cloudToneAmt
                property real rainAmt: smartSky.rainAmt
                property real bodyVis: smartSky.bodyShow
                property vector2d bodyPos: Qt.vector2d(vp.bodyNormX, vp.bodyNormY)
                property color bodyColor: smartSky.activeBodyColor
                property color accentColor: vp.page.cAccent
                property real sunUp: smartSky.sunUp ? 1.0 : 0.0
                property real glowPower: vp.bodyLightPower
            }

            // Layer 1C: Mountain Ranges, Valley Mist & Pine Forest IN FRONT of Sun/Rays (sinks beneath camera on liftoff!)
            MinimalWeatherMountains {
                anchors.fill: parent
                y: vp.ascentT * 170
                scale: 1.0 + vp.ascentT * 0.14
                vfxTime: smartSky.time
                daylight: smartSky.light
                golden: vp.golden
                sunWeight: smartSky.sunUp ? 1.0 : 0.0
                bodyNormX: vp.bodyNormX
                bodyNormY: vp.bodyNormY
                bodyVis: smartSky.bodyShow
                mistAmt: smartSky.mistAmt
                weatherDim: smartSky.bodyShow * (1.0 - smartSky.rainAmt * 0.55)
                skyMid: smartSky.skyMidCol
                skyLow: smartSky.skyLowCol
                groundCol: smartSky.groundCol
                bodyCol: smartSky.activeBodyColor
                lightPower: vp.bodyLightPower
            }

            // Layer 1D: Foreground Precipitation & Lightning (falls naturally IN FRONT of mountains & pines!)
            Item {
                anchors.fill: parent
                y: vp.ascentT * 80
                clip: true

                // Wind-angled rain streaks over the mountains
                Repeater {
                    model: 64
                    Rectangle {
                        required property int index
                        visible: smartSky.rainAmt * 64 > index
                        readonly property real vy: 430 + smartSky.rnd(index + 11) * 190
                        readonly property real spanX: parent.width + 220
                        width: 1.2
                        height: 13 + smartSky.rnd(index + 19) * 10
                        radius: 0.6
                        color: "#e2eeff"
                        opacity: (0.22 + smartSky.rnd(index + 29) * 0.28) * smartSky.rainAmt
                        rotation: -Math.atan2(smartSky.windX, vy) * 180 / Math.PI
                        x: (((smartSky.rnd(index + 31) * spanX + smartSky.drift) % spanX) + spanX) % spanX - 110
                        y: ((smartSky.rnd(index + 41) * (parent.height + 30) + smartSky.time * vy) % (parent.height + 30)) - 30
                    }
                }

                // Soft drifting snow over mountains
                Repeater {
                    model: 48
                    Rectangle {
                        required property int index
                        visible: smartSky.snowAmt * 48 > index
                        readonly property real vy: 28 + smartSky.rnd(index + 51) * 32
                        readonly property real spanX: parent.width + 80
                        width: 2.0 + smartSky.rnd(index + 61) * 2.2
                        height: width
                        radius: width * 0.5
                        color: "#ffffff"
                        opacity: (0.48 + smartSky.rnd(index + 71) * 0.42) * smartSky.snowAmt
                        x: (((smartSky.rnd(index + 81) * spanX + smartSky.drift * 0.36 + Math.sin(smartSky.time * 1.1 + index) * 14) % spanX) + spanX) % spanX - 40
                        y: ((smartSky.rnd(index + 91) * (parent.height + 16) + smartSky.time * vy) % (parent.height + 16)) - 16
                    }
                }

                // Storm flash illumination over the peaks
                Rectangle {
                    anchors.fill: parent
                    visible: smartSky.flash > 0.04
                    color: Qt.rgba(0.84, 0.91, 1.0, smartSky.flash * 0.26)
                }
            }
        }

        // ════════════════ 2. ORBITAL EARTH CAMERA WITH ASCENT CURVATURE & PITCH ════════════════
        ShaderEffect {
            id: earthOrbitShader
            anchors.fill: parent
            visible: vp.spaceFade > 0.005
                && texDayImg.status === Image.Ready
                && texNightImg.status === Image.Ready
                && texMoonImg.status === Image.Ready
                && texMaskImg.status === Image.Ready
            opacity: vp.spaceFade
            fragmentShader: Qt.resolvedUrl("shaders/earth_ascent.frag.qsb")

            property color accentColor: vp.page.cAccent
            property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
            property real time: vp.page.orbitClock
            property real camYawOffset: vp.smoothYaw
            property real locLat: vp.page.locLat
            property real locLon: vp.page.locLon
            property real moonPhase: vp.orbitMoonPhase
            property real ascent: vp.ascentT
            property vector3d sunDir: vp.sunOrbit.dir
            property variant texDay: texDayImg
            property variant texNight: texNightImg
            property variant texMoon: texMoonImg
            property variant texMasks: texMaskImg
        }

        // ════════════════ 3. MID-ASCENT STRATOSPHERIC SPEED STREAKS ════════════════
        Item {
            anchors.fill: parent
            visible: vp.streakFade > 0.02
            opacity: vp.streakFade * 0.45
            Repeater {
                model: 16
                Rectangle {
                    required property int index
                    readonly property real rx: ((Math.sin(index * 19.3) * 43758.5) % 1 + 1) % 1
                    readonly property real ry: ((Math.sin(index * 47.1) * 19341.2) % 1 + 1) % 1
                    x: rx * parent.width
                    y: ((ry + vp.ascentT * (1.8 + (index % 3) * 0.5)) % 1.2) * parent.height - 24
                    width: 1.2
                    height: 16 + (index % 4) * 10
                    radius: 0.6
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(0.85, 0.92, 1.0, 0.0) }
                        GradientStop { position: 0.5; color: Qt.rgba(0.85, 0.92, 1.0, 0.8) }
                        GradientStop { position: 1.0; color: Qt.rgba(0.85, 0.92, 1.0, 0.0) }
                    }
                }
            }
        }
    }

    // Crisp luminous viewport glass rim
    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Qt.rgba(0, 0, 0, 0)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.18)
    }

    // Whole viewport click toggles Ground <-> Space liftoff/descent
    MouseArea {
        id: vpClick
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: vp.toggleSpace()
    }

    // ════════════════ GROUND HUD OVERLAYS ════════════════
    Item {
        anchors.fill: parent
        opacity: Math.max(0, 1 - vp.ascentT * 2.2)
        visible: opacity > 0.01

        // Top-left frosted City + Condition pill
        Rectangle {
            x: 12; y: 12
            height: 26
            width: cityRow.implicitWidth + 18
            radius: 13
            color: Qt.rgba(0.04, 0.07, 0.14, 0.46)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.16)
            Row {
                id: cityRow; anchors.centerIn: parent; spacing: 6
                Text { text: "󰍎"; font.family: ThemeBackend.iconFont; font.pixelSize: 12; color: "#ffffff"; anchors.verticalCenter: parent.verticalCenter }
                Text { text: vp.page.cityLabel; font.family: ThemeBackend.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: "#ffffff"; anchors.verticalCenter: parent.verticalCenter }
                Text { text: "·"; font.family: ThemeBackend.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: Qt.rgba(0.90, 0.94, 1.0, 0.60); anchors.verticalCenter: parent.verticalCenter }
                Text { text: vp.page.activeConditionDesc; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Medium; color: Qt.rgba(0.90, 0.94, 1.0, 0.78); anchors.verticalCenter: parent.verticalCenter }
            }
        }

        // Top-right Temperature + Feels Like
        Column {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 0
            Text {
                anchors.right: parent.right
                text: Math.round(vp.page.curTemp) + "°"
                font.family: ThemeBackend.fontFamily
                font.pixelSize: 34
                font.weight: Font.Bold
                color: "#ffffff"
            }
            Text {
                anchors.right: parent.right
                text: "Feels like " + Math.round(vp.page.curFeels) + "°"
                font.family: ThemeBackend.fontFamily
                font.pixelSize: 10
                font.weight: Font.Medium
                color: Qt.rgba(0.95, 0.97, 1.0, 0.85)
            }
        }

        // Bottom-left Calendar <-> Atmosphere pill
        Rectangle {
            anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 12
            width: 68; height: 30; radius: 15
            color: Qt.rgba(0.03, 0.06, 0.12, 0.56)
            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.18)

            Rectangle {
                y: 3; width: 31; height: 24; radius: 12
                x: 3 + vp.page.groundView * 31
                Behavior on x { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                color: Qt.rgba(vp.page.cAccent.r, vp.page.cAccent.g, vp.page.cAccent.b, 0.88)
            }
            Row {
                x: 3; y: 3
                Repeater {
                    model: ["󰃭", "󰖝"]
                    Item {
                        required property string modelData
                        required property int index
                        readonly property bool sel: vp.page.groundView === index
                        width: 31; height: 24
                        Text {
                            anchors.centerIn: parent; text: modelData
                            font.family: ThemeBackend.iconFont; font.pixelSize: 13
                            color: sel ? vp.page.onAccent : Qt.rgba(0.90, 0.94, 1.0, 0.72)
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: vp.switchGroundView(index)
                        }
                    }
                }
            }
        }
    }
}
