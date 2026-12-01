import QtQuick
import "../../../"
import "../../../ui/expressive"

// Smart Music Expressive Morphing Bottom Bar (width = 376px):
// - Transport cluster slides out smoothly when EQ opens; Play/Pause uses morphing ExShape (circle <-> spinning cookie)
// - Equalizer toggle glides to x = 0; Preset strip emerges; Select <-> Save/Saved action pill morphs
// - Full Dark / Light / Liquid Glass / Mirror / Theme adaptive colors + Expressive corner-radius press springs
Item {
    id: bottomBar
    property var st: null

    // 4A. TRANSPORT CLUSTER
    Item {
        id: transportGroup
        width: 138; height: 44
        anchors.verticalCenter: parent.verticalCenter
        x: (bottomBar.st && bottomBar.st.eqOpen) ? -34 : 0
        opacity: (bottomBar.st && bottomBar.st.eqOpen) ? 0.0 : 1.0
        scale: (bottomBar.st && bottomBar.st.eqOpen) ? 0.84 : 1.0
        enabled: bottomBar.st ? !bottomBar.st.eqOpen : true
        visible: opacity > 0.01
        Behavior on x       { SpringAnimation { spring: ExMotion.qtSpring("spatialDefault"); damping: ExMotion.qtDamping("spatialDefault") } }
        Behavior on scale   { SpringAnimation { spring: ExMotion.qtSpring("spatialDefault"); damping: ExMotion.qtDamping("spatialDefault") } }
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            // Previous
            Rectangle {
                width: 36; height: 36
                radius: prevMa.pressed ? 11 : 18
                anchors.verticalCenter: parent.verticalCenter
                color: prevMa.containsMouse ? (bottomBar.st ? bottomBar.st.surfaceHover : ThemeBackend.surface1) : (bottomBar.st ? bottomBar.st.surfaceTint : Qt.rgba(0,0,0,0))
                border.width: 1; border.color: bottomBar.st ? bottomBar.st.hairline : ThemeBackend.surface2
                opacity: (bottomBar.st && bottomBar.st.canPrev) ? 1.0 : 0.45
                scale: prevMa.pressed ? 0.93 : 1.0
                Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                Behavior on scale  { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                Behavior on color  { ColorAnimation { duration: 140 } }

                Text { anchors.centerIn: parent; text: "󰒮"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: bottomBar.st ? bottomBar.st.ink : ThemeBackend.text }
                MouseArea {
                    id: prevMa; anchors.fill: parent; hoverEnabled: true
                    enabled: bottomBar.st ? bottomBar.st.canPrev : false
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (bottomBar.st) bottomBar.st.prevTrack()
                }
            }

            // Hero Play / Pause (Expressive ExShape circle <-> gently spinning 8-lobe cookie)
            Item {
                width: 44; height: 44
                anchors.verticalCenter: parent.verticalCenter
                scale: playMa.pressed ? 0.90 : (playMa.containsMouse ? 1.05 : 1.0)
                Behavior on scale { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }

                ExShape {
                    anchors.fill: parent
                    shape: (bottomBar.st && bottomBar.st.playing) ? "cookie" : "circle"
                    lobes: 8
                    color: bottomBar.st ? bottomBar.st.accent : ThemeBackend.mauve
                    NumberAnimation on spin {
                        from: 0; to: 360; duration: 18000; loops: Animation.Infinite
                        running: bottomBar.visible && Boolean(bottomBar.st && bottomBar.st.active && bottomBar.st.playing && !bottomBar.st.eqOpen)
                    }
                }
                Text {
                    anchors.centerIn: parent
                    text: (bottomBar.st && bottomBar.st.playing) ? "󰏤" : "󰐊"
                    font.family: ThemeBackend.iconFont; font.pixelSize: 19
                    color: bottomBar.st ? bottomBar.st.onAccent : ThemeBackend.crust
                }
                MouseArea {
                    id: playMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: if (bottomBar.st) bottomBar.st.togglePlay()
                }
            }

            // Next
            Rectangle {
                width: 36; height: 36
                radius: nextMa.pressed ? 11 : 18
                anchors.verticalCenter: parent.verticalCenter
                color: nextMa.containsMouse ? (bottomBar.st ? bottomBar.st.surfaceHover : ThemeBackend.surface1) : (bottomBar.st ? bottomBar.st.surfaceTint : Qt.rgba(0,0,0,0))
                border.width: 1; border.color: bottomBar.st ? bottomBar.st.hairline : ThemeBackend.surface2
                opacity: (bottomBar.st && bottomBar.st.canNext) ? 1.0 : 0.45
                scale: nextMa.pressed ? 0.93 : 1.0
                Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                Behavior on scale  { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                Behavior on color  { ColorAnimation { duration: 140 } }

                Text { anchors.centerIn: parent; text: "󰒭"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: bottomBar.st ? bottomBar.st.ink : ThemeBackend.text }
                MouseArea {
                    id: nextMa; anchors.fill: parent; hoverEnabled: true
                    enabled: bottomBar.st ? bottomBar.st.canNext : false
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (bottomBar.st) bottomBar.st.nextTrack()
                }
            }
        }
    }

    // 4B. EQUALIZER TOGGLE PILL (glides to x = 0 when pressed)
    Rectangle {
        id: eqBtn
        x: (bottomBar.st && bottomBar.st.eqOpen) ? 0 : 148
        anchors.verticalCenter: parent.verticalCenter
        width: 96; height: 36
        radius: eqBtnMa.pressed ? 11 : 18
        z: 4
        color: (bottomBar.st && bottomBar.st.eqOpen)
            ? Qt.rgba(bottomBar.st.accent.r, bottomBar.st.accent.g, bottomBar.st.accent.b, bottomBar.st.isLight ? 0.16 : 0.20)
            : (eqBtnMa.containsMouse ? (bottomBar.st ? bottomBar.st.surfaceHover : ThemeBackend.surface1) : (bottomBar.st ? bottomBar.st.surfaceTint : ThemeBackend.surface0))
        border.width: 1
        border.color: (bottomBar.st && bottomBar.st.eqOpen)
            ? Qt.rgba(bottomBar.st.accent.r, bottomBar.st.accent.g, bottomBar.st.accent.b, 0.65)
            : (bottomBar.st ? bottomBar.st.hairline : ThemeBackend.surface2)
        scale: eqBtnMa.pressed ? 0.94 : 1.0

        Behavior on x            { SpringAnimation { spring: ExMotion.qtSpring("spatialDefault"); damping: ExMotion.qtDamping("spatialDefault") } }
        Behavior on radius       { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
        Behavior on scale        { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
        Behavior on color        { ColorAnimation { duration: 160 } }
        Behavior on border.color { ColorAnimation { duration: 160 } }

        Row {
            anchors.centerIn: parent; spacing: 6
            Text {
                text: (bottomBar.st && bottomBar.st.eqOpen) ? "󰁍" : "󰺢"
                font.family: ThemeBackend.iconFont; font.pixelSize: 13
                color: bottomBar.st ? (bottomBar.st.eqOpen ? bottomBar.st.accent : bottomBar.st.inkSoft) : ThemeBackend.text
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: "Equalizer"
                font.family: ThemeBackend.fontFamily; font.pixelSize: 11
                font.weight: (bottomBar.st && bottomBar.st.eqOpen) ? Font.DemiBold : Font.Medium
                color: bottomBar.st ? (bottomBar.st.eqOpen ? bottomBar.st.ink : bottomBar.st.inkSoft) : ThemeBackend.text
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        MouseArea {
            id: eqBtnMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: if (bottomBar.st) bottomBar.st.toggleEq()
        }
    }

    // 4C. PRESET STRIP (emerges right of Equalizer pill when eqOpen)
    Rectangle {
        id: presetPill
        x: (bottomBar.st && bottomBar.st.eqOpen) ? 104 : 68
        anchors.verticalCenter: parent.verticalCenter
        width: 184; height: 36; radius: 18
        opacity: (bottomBar.st && bottomBar.st.eqOpen) ? 1.0 : 0.0
        scale: (bottomBar.st && bottomBar.st.eqOpen) ? 1.0 : 0.88
        enabled: Boolean(bottomBar.st && bottomBar.st.eqOpen)
        visible: opacity > 0.01
        z: 2
        color: bottomBar.st ? bottomBar.st.surfaceTint : ThemeBackend.surface0
        border.width: 1; border.color: bottomBar.st ? bottomBar.st.hairline : ThemeBackend.surface2

        Behavior on x       { SpringAnimation { spring: ExMotion.qtSpring("spatialDefault"); damping: ExMotion.qtDamping("spatialDefault") } }
        Behavior on scale   { SpringAnimation { spring: ExMotion.qtSpring("spatialDefault"); damping: ExMotion.qtDamping("spatialDefault") } }
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        Item {
            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 34
            Text { anchors.centerIn: parent; text: "󰅁"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: bottomBar.st ? (pPrevMa.containsMouse ? bottomBar.st.ink : bottomBar.st.inkMuted) : ThemeBackend.text }
            MouseArea { id: pPrevMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (bottomBar.st) bottomBar.st.eq.pickPreset(bottomBar.st.eq.presetIdx - 1) }
        }

        Item {
            anchors.left: parent.left; anchors.leftMargin: 34
            anchors.right: parent.right; anchors.rightMargin: 34
            anchors.top: parent.top; anchors.bottom: parent.bottom
            Row {
                anchors.centerIn: parent; spacing: 5
                Rectangle {
                    visible: Boolean(bottomBar.st && bottomBar.st.eq.presetName === "Custom")
                    width: 5; height: 5; radius: 3; anchors.verticalCenter: parent.verticalCenter
                    color: bottomBar.st ? bottomBar.st.accent : ThemeBackend.mauve
                }
                Text {
                    text: bottomBar.st ? (bottomBar.st.eq.presetName === "Custom" ? "Custom" : I18n.t("music.presets." + bottomBar.st.eq.presetName.toLowerCase(), bottomBar.st.eq.presetName)) : ""
                    font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.Medium
                    color: bottomBar.st ? bottomBar.st.ink : ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: { if (bottomBar.st) { bottomBar.st.presetMenuOpen = !bottomBar.st.presetMenuOpen; Sounds.playSfx("reusables/clickbutton/click.wav"); } }
                onWheel: (w) => { if (bottomBar.st) { bottomBar.st.eq.pickPreset(bottomBar.st.eq.presetIdx + (w.angleDelta.y > 0 ? -1 : 1)); w.accepted = true; } }
            }
        }

        Item {
            anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 34
            Text { anchors.centerIn: parent; text: "󰅂"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: bottomBar.st ? (pNextMa.containsMouse ? bottomBar.st.ink : bottomBar.st.inkMuted) : ThemeBackend.text }
            MouseArea { id: pNextMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (bottomBar.st) bottomBar.st.eq.pickPreset(bottomBar.st.eq.presetIdx + 1) }
        }
    }

    // 4D. MORPHING ACTION PILL: [ Select ] <-> [ Save / Saved ]
    signal pickLyricsFile()
    Rectangle {
        id: actionBtn
        x: (bottomBar.st && bottomBar.st.eqOpen) ? 296 : 254
        width: (bottomBar.st && bottomBar.st.eqOpen) ? 80 : 84
        height: 36; radius: actMa.pressed ? 11 : 18
        anchors.verticalCenter: parent.verticalCenter
        z: 3
        readonly property bool usable: bottomBar.st ? (bottomBar.st.eqOpen ? true : bottomBar.st.hasTrack) : false
        readonly property bool highlight: Boolean(bottomBar.st && bottomBar.st.eqOpen && bottomBar.st.eq.pending)
        opacity: usable ? 1.0 : 0.45
        color: highlight
            ? bottomBar.st.accent
            : (actMa.containsMouse ? (bottomBar.st ? bottomBar.st.surfaceHover : ThemeBackend.surface1) : (bottomBar.st ? bottomBar.st.surfaceTint : ThemeBackend.surface0))
        border.width: highlight ? 0 : 1
        border.color: bottomBar.st ? bottomBar.st.hairline : ThemeBackend.surface2
        scale: actMa.pressed ? 0.94 : 1.0

        Behavior on x      { SpringAnimation { spring: ExMotion.qtSpring("spatialDefault"); damping: ExMotion.qtDamping("spatialDefault") } }
        Behavior on width  { SpringAnimation { spring: ExMotion.qtSpring("spatialDefault"); damping: ExMotion.qtDamping("spatialDefault") } }
        Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
        Behavior on scale  { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
        Behavior on color  { ColorAnimation { duration: 160 } }

        Row {
            anchors.centerIn: parent; spacing: 5
            Text {
                text: (bottomBar.st && bottomBar.st.eqOpen) ? (bottomBar.st.eq.pending ? "󰆓" : "󰄬") : "󰈔"
                font.family: ThemeBackend.iconFont; font.pixelSize: 13
                color: bottomBar.st ? (actionBtn.highlight ? bottomBar.st.onAccent : (bottomBar.st.eqOpen ? bottomBar.st.inkMuted : bottomBar.st.inkSoft)) : ThemeBackend.text
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: (bottomBar.st && bottomBar.st.eqOpen) ? (bottomBar.st.eq.pending ? "Save" : "Saved") : "Select"
                font.family: ThemeBackend.fontFamily; font.pixelSize: 11
                font.weight: actionBtn.highlight ? Font.DemiBold : Font.Medium
                color: bottomBar.st ? (actionBtn.highlight ? bottomBar.st.onAccent : (bottomBar.st.eqOpen ? bottomBar.st.inkMuted : bottomBar.st.inkSoft)) : ThemeBackend.text
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        MouseArea {
            id: actMa; anchors.fill: parent; enabled: actionBtn.usable; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!bottomBar.st) return;
                if (bottomBar.st.eqOpen) bottomBar.st.eq.save();
                else {
                    Sounds.playSfx("reusables/clickbutton/click.wav");
                    bottomBar.pickLyricsFile();
                }
            }
        }
    }
}
