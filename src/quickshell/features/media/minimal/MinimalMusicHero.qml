import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../ui"
import "../../../ui/expressive"
import "."

// Minimal Music's top deck (625 x 252): the Acoustic Silk light wave (acoustic_field.frag, follows 8 Cava bands;
// Edit module "Wave"), the sleeve + vinyl, title / artist with player and volume chips, Play/Pause (ExShape
// circle <-> cookie), Prev/Next, a 20-bar spectrum (Edit module "Visualizer") and the seek line.
Item {
    id: hero
    property var st: null
    signal openAudioTab()

    readonly property bool playing: st ? st.playing : false

    // 1. NEW GPU FRAGMENT SHADER: Acoustic Silk & Spectral Resonance Field
    ShaderEffect {
        id: acousticShader
        anchors.fill: parent
        visible: hero.st ? (hero.st.active && hero.st.showWave) : false
        blending: true
        fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/audio/acoustic_field.frag.qsb"

        property vector2d itemSize: Qt.vector2d(width, height)
        property real time: hero.st ? hero.st.shaderTime : 0
        property real playing: hero.st ? hero.st.smoothPlaying : 0
        property real bass: hero.st ? hero.st.bassEnergy : 0
        property real mid: hero.st ? hero.st.midEnergy : 0
        property real treble: hero.st ? hero.st.trebleEnergy : 0
        property real isLight: (hero.st && hero.st.isLight) ? 1.0 : 0.0
        property real isGlass: (hero.st && hero.st.isGlass) ? 1.0 : 0.0
        property color accentColor: hero.st ? hero.st.cAccent : ThemeBackend.mauve
        property color accentAlt: hero.st ? hero.st.cAccentAlt : ThemeBackend.lavender
        property vector4d bands0: hero.st
            ? Qt.vector4d(hero.st.bands8[0], hero.st.bands8[1], hero.st.bands8[2], hero.st.bands8[3])
            : Qt.vector4d(0, 0, 0, 0)
        property vector4d bands1: hero.st
            ? Qt.vector4d(hero.st.bands8[4], hero.st.bands8[5], hero.st.bands8[6], hero.st.bands8[7])
            : Qt.vector4d(0, 0, 0, 0)
    }

    // Main Hero Layout
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        anchors.topMargin: 18
        anchors.bottomMargin: 10
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 168
            spacing: 18

            MinimalMusicSleeve {
                Layout.preferredWidth: 196
                Layout.preferredHeight: 164
                Layout.alignment: Qt.AlignVCenter
                st: hero.st
            }

            // ── RIGHT: TRACK IDENTITY + EXPRESSIVE TRANSPORT + SPECTRUM ──
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8

                // Top quiet metadata pills: Source + Output/Volume
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    // Source pill (cycles MPRIS players or demo tracks)
                    Rectangle {
                        height: 24
                        width: Math.min(180, srcRow.implicitWidth + 18)
                        radius: 12
                        color: srcMa.containsMouse
                            ? (hero.st ? hero.st.cSurface1 : ThemeBackend.surface1)
                            : (hero.st ? hero.st.cCardBg : ThemeBackend.surface0)
                        border.width: 1
                        border.color: hero.st ? hero.st.cBorder : ThemeBackend.surface2

                        Row {
                            id: srcRow
                            anchors.centerIn: parent
                            spacing: 6
                            Rectangle {
                                width: 6; height: 6; radius: 3
                                anchors.verticalCenter: parent.verticalCenter
                                color: hero.playing ? (hero.st ? hero.st.cAccent : ThemeBackend.mauve) : (hero.st ? hero.st.cMuted : ThemeBackend.subtext1)
                            }
                            Text {
                                text: hero.st ? hero.st.sourceName : "Media"
                                elide: Text.ElideRight
                                width: Math.min(implicitWidth, 144)
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: hero.st ? hero.st.cSubtext : ThemeBackend.subtext0
                            }
                        }
                        MouseArea {
                            id: srcMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (hero.st) hero.st.cycleSource()
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Output quick-chip (click opens Audio tab, wheel steps volume)
                    Rectangle {
                        height: 24
                        width: Math.min(168, outRow.implicitWidth + 18)
                        radius: 12
                        color: outMa.containsMouse
                            ? (hero.st ? hero.st.cSurface1 : ThemeBackend.surface1)
                            : (hero.st ? hero.st.cCardBg : ThemeBackend.surface0)
                        border.width: 1
                        border.color: hero.st ? hero.st.cBorder : ThemeBackend.surface2

                        Row {
                            id: outRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                text: hero.st ? hero.st.deviceIcon : "󰓃"
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: 12
                                color: hero.st ? hero.st.cAccent : ThemeBackend.mauve
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: hero.st ? (hero.st.muted ? "Muted" : Math.round(hero.st.volumePct) + "%") : "50%"
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                color: hero.st ? hero.st.cText : ThemeBackend.text
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        MouseArea {
                            id: outMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: hero.openAudioTab()
                            onWheel: (w) => {
                                if (hero.st) hero.st.stepVolume(w.angleDelta.y > 0 ? 5 : -5);
                                w.accepted = true;
                            }
                        }
                    }
                }

                // Editorial Track Title (marquee when long) + Artist
                Column {
                    Layout.fillWidth: true
                    spacing: 3

                    Item {
                        id: titleViewport
                        width: parent.width
                        height: 29
                        clip: true

                        readonly property bool overflows: titlePrimary.implicitWidth > width
                        Item {
                            id: marqueeTrack
                            height: parent.height
                            Row {
                                spacing: 44
                                Text {
                                    id: titlePrimary
                                    text: hero.st ? hero.st.title : "Nothing playing"
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: 21
                                    font.weight: Font.Bold
                                    color: hero.st ? hero.st.cText : ThemeBackend.text
                                }
                                Text {
                                    text: titlePrimary.text
                                    visible: titleViewport.overflows
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: 21
                                    font.weight: Font.Bold
                                    color: hero.st ? hero.st.cText : ThemeBackend.text
                                }
                            }
                            SequentialAnimation on x {
                                loops: Animation.Infinite
                                running: hero.visible && titleViewport.overflows && (hero.st ? hero.st.active : false)
                                PauseAnimation { duration: 2400 }
                                NumberAnimation {
                                    from: 0
                                    to: -(titlePrimary.implicitWidth + 44)
                                    duration: Math.max(2500, (titlePrimary.implicitWidth + 44) * 24)
                                }
                                PropertyAction { target: marqueeTrack; property: "x"; value: 0 }
                            }
                            Binding {
                                target: marqueeTrack
                                property: "x"
                                value: 0
                                when: !titleViewport.overflows
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: (hero.st && hero.st.artist !== "") ? hero.st.artist : "Ready to play"
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: hero.st ? hero.st.cSubtext : ThemeBackend.subtext0
                    }
                }

                Item { Layout.fillHeight: true }

                // Expressive Transport + Live 20-bar Spectrum Ribbon
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    // Previous button
                    Rectangle {
                        width: 38; height: 38
                        radius: prevMa.pressed ? 11 : 19
                        Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                        color: prevMa.containsMouse
                            ? (hero.st ? hero.st.cSurface1 : ThemeBackend.surface1)
                            : (hero.st ? hero.st.cCardBg : ThemeBackend.surface0)
                        border.width: 1
                        border.color: hero.st ? hero.st.cBorder : ThemeBackend.surface2
                        opacity: (hero.st && hero.st.canPrev) ? 1.0 : 0.42

                        Text {
                            anchors.centerIn: parent
                            text: "󰒮"
                            font.family: ThemeBackend.iconFont
                            font.pixelSize: 16
                            color: hero.st ? hero.st.cText : ThemeBackend.text
                        }
                        MouseArea {
                            id: prevMa
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: hero.st ? hero.st.canPrev : false
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (hero.st) hero.st.prevTrack()
                        }
                    }

                    // Hero Play / Pause Morphing ExShape (circle <-> spinning 8-lobe cookie)
                    Item {
                        width: 52; height: 52
                        scale: playMa.pressed ? 0.90 : (playMa.containsMouse ? 1.04 : 1.0)
                        Behavior on scale { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }

                        ExShape {
                            id: playBadge
                            anchors.fill: parent
                            shape: hero.playing ? "cookie" : "circle"
                            lobes: 8
                            color: hero.st ? hero.st.cAccent : ThemeBackend.mauve
                            NumberAnimation on spin {
                                from: 0; to: 360; duration: 18000
                                loops: Animation.Infinite
                                running: hero.visible && hero.playing && (hero.st ? hero.st.active : false)
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: hero.playing ? "󰏤" : "󰐊"
                            font.family: ThemeBackend.iconFont
                            font.pixelSize: 22
                            color: hero.st ? hero.st.cOnAccent : ThemeBackend.crust
                        }
                        MouseArea {
                            id: playMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (hero.st) hero.st.togglePlay()
                        }
                    }

                    // Next button
                    Rectangle {
                        width: 38; height: 38
                        radius: nextMa.pressed ? 11 : 19
                        Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                        color: nextMa.containsMouse
                            ? (hero.st ? hero.st.cSurface1 : ThemeBackend.surface1)
                            : (hero.st ? hero.st.cCardBg : ThemeBackend.surface0)
                        border.width: 1
                        border.color: hero.st ? hero.st.cBorder : ThemeBackend.surface2
                        opacity: (hero.st && hero.st.canNext) ? 1.0 : 0.42

                        Text {
                            anchors.centerIn: parent
                            text: "󰒭"
                            font.family: ThemeBackend.iconFont
                            font.pixelSize: 16
                            color: hero.st ? hero.st.cText : ThemeBackend.text
                        }
                        MouseArea {
                            id: nextMa
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: hero.st ? hero.st.canNext : false
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (hero.st) hero.st.nextTrack()
                        }
                    }

                    Item { Layout.preferredWidth: 4 }

                    // Live 20-bar acoustic pill visualizer (rests as calm dotted baseline when paused)
                    Item {
                        visible: hero.st ? hero.st.showBars : false
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        Layout.alignment: Qt.AlignVCenter

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            spacing: 4
                            Repeater {
                                model: 20
                                Item {
                                    required property int index
                                    width: 4
                                    height: 32
                                    readonly property real lvl: (hero.st && hero.st.bars20 && hero.st.bars20.length > index)
                                        ? Number(hero.st.bars20[index] || 0) : 0
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 4
                                        height: Math.max(4, Math.round(4 + lvl * 28))
                                        radius: 2
                                        color: hero.st
                                            ? Qt.rgba(hero.st.cAccent.r, hero.st.cAccent.g, hero.st.cAccent.b, 0.32 + lvl * 0.68)
                                            : ThemeBackend.mauve
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── FULL-WIDTH WAVY SEEK BAR (Real Shell WavySeekBar) + TABULAR TIME ──
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            WavySeekBar {
                id: seekBar
                Layout.fillWidth: true
                Layout.preferredHeight: 24
                from: 0
                to: hero.st ? Math.max(1, hero.st.duration) : 1
                playing: hero.playing
                active: hero.visible && (hero.st ? hero.st.active : false)
                waveColor: hero.st ? hero.st.cAccent : ThemeBackend.mauve
                trackAlpha: hero.st && hero.st.isLight ? 0.22 : 0.28
                enabled: hero.st ? hero.st.canSeek : false
                onMoved: (val) => { if (hero.st) hero.st.seekTo(val); }
            }
            // WavySeekBar writes `value` itself while pressed, which would cut a plain binding for good and
            // leave the line behind every later seek (lyrics, other styles); this keeps it on the player
            Binding {
                target: seekBar
                property: "value"
                value: hero.st ? hero.st.seekPosition : 0
                when: !seekBar.isDragging
                restoreMode: Binding.RestoreNone
            }

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: hero.st ? hero.st.formatTime(hero.st.position) : "00:00"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: hero.st ? hero.st.cSubtext : ThemeBackend.subtext0
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: hero.st ? hero.st.formatTime(hero.st.duration) : "00:00"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: hero.st ? hero.st.cMuted : ThemeBackend.subtext1
                }
            }
        }
    }
}
