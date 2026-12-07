import QtQuick
import QtQuick.Effects
import "../../../"

// Minimal Music's "Orbs" background (Edit module → Background): a soft blurred wash of the album cover and three
// blurred accent orbs drifting slowly (only while playing; they keep their spot when paused). "Plain" hides it.
Item {
    id: bd
    property var st: null
    readonly property real orbitPhase: st ? st.orbitTime : 0.6
    visible: Boolean(st && st.showBgOrbs)

    // 1. Subtle blurred album-cover color atmosphere across the whole card
    Image {
        id: bgCoverSrc
        anchors.fill: parent
        source: bd.st ? bd.st.coverUrl : ""
        sourceSize.width: 120
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        retainWhileLoading: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: bgCoverSrc
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        saturation: 0.30
        autoPaddingEnabled: false
        opacity: (bgCoverSrc.status === Image.Ready && bd.st && bd.st.hasTrack)
            ? (bd.st.isLight ? 0.09 : (bd.st.isGlass ? 0.11 : 0.14))
            : 0.0
        Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.InOutQuad } }
    }

    // 2. Endless Slow-Drifting Circular Orbs (remembers exact spot on pause, resumes seamlessly)
    Item {
        id: orbsSrc
        anchors.fill: parent
        visible: false
        layer.enabled: true

        readonly property real playBoost: (bd.st && bd.st.playing) ? 1.0 : 0.38
        readonly property real bassLift: (bd.st && bd.st.playing) ? (1.0 + bd.st.bassEnergy * 0.08) : 1.0

        // Primary accent orb drifting lazily across the card
        Rectangle {
            width: 340
            height: 340
            radius: 170
            scale: orbsSrc.bassLift
            x: orbsSrc.width * 0.5 - width * 0.5 + Math.cos(bd.orbitPhase) * 145
            y: orbsSrc.height * 0.44 - height * 0.5 + Math.sin(bd.orbitPhase * 0.77) * 95
            color: bd.st ? bd.st.cAccent : ThemeBackend.mauve
            opacity: (bd.st && bd.st.isLight ? 0.16 : 0.13) * orbsSrc.playBoost
            Behavior on opacity { NumberAnimation { duration: 700 } }
        }

        // Secondary harmonic orb counter-drifting smoothly
        Rectangle {
            width: 380
            height: 380
            radius: 190
            scale: orbsSrc.bassLift
            x: orbsSrc.width * 0.5 - width * 0.5 + Math.sin(bd.orbitPhase * 0.63 + 1.9) * -155
            y: orbsSrc.height * 0.60 - height * 0.5 + Math.cos(bd.orbitPhase * 0.89 + 0.8) * 105
            color: bd.st ? bd.st.cAccentAlt : ThemeBackend.blue
            opacity: (bd.st && bd.st.isLight ? 0.13 : 0.11) * orbsSrc.playBoost
            Behavior on opacity { NumberAnimation { duration: 700 } }
        }

        // Soft third orb drifting slowly behind the lower console card
        Rectangle {
            width: 280
            height: 280
            radius: 140
            x: orbsSrc.width * 0.5 - width * 0.5 + Math.cos(bd.orbitPhase * 0.51 + 3.6) * 130
            y: orbsSrc.height * 0.72 - height * 0.5 + Math.sin(bd.orbitPhase * 0.69 + 2.4) * 70
            color: bd.st ? Qt.tint(bd.st.cAccent, Qt.rgba(ThemeBackend.blue.r, ThemeBackend.blue.g, ThemeBackend.blue.b, 0.35)) : ThemeBackend.lavender
            opacity: (bd.st && bd.st.isLight ? 0.11 : 0.09) * orbsSrc.playBoost
            Behavior on opacity { NumberAnimation { duration: 700 } }
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: orbsSrc
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        autoPaddingEnabled: false
        opacity: bd.st && bd.st.isGlass ? 0.68 : 1.0
    }
}
