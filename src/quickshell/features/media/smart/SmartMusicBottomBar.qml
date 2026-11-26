import QtQuick
import "../../../"

Item {
    id: bottomBar
    property var stageRef: null

    opacity: (stageRef && stageRef.host) ? stageRef.host.introControls : 1.0

    // 4A. TRANSPORT CLUSTER (slides left + shrinks + hides when Equalizer opens)
    Item {
        id: transportGroup
        width: 134; height: 42
        x: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? -34 : 0
        opacity: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? 0.0 : 1.0
        scale: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? 0.84 : 1.0
        enabled: bottomBar.stageRef ? !bottomBar.stageRef.eqOpen : true
        visible: opacity > 0.01
        Behavior on x       { SpringAnimation { spring: 4.5; damping: 0.36 } }
        Behavior on scale   { SpringAnimation { spring: 4.5; damping: 0.36 } }
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        Row {
            anchors.verticalCenter: parent.verticalCenter; spacing: 10
            Rectangle {
                width: 36; height: 36; radius: 18; anchors.verticalCenter: parent.verticalCenter
                color: prevMa.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                border.width: 1; border.color: bottomBar.stageRef ? bottomBar.stageRef.hairline : ThemeBackend.surface2
                Text { anchors.centerIn: parent; text: "󰒮"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: bottomBar.stageRef ? bottomBar.stageRef.ink : ThemeBackend.text }
                MouseArea {
                    id: prevMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: if (bottomBar.stageRef && bottomBar.stageRef.player && bottomBar.stageRef.player.canGoPrevious) { Sounds.playSfx("reusables/iconbutton/click.wav"); bottomBar.stageRef.player.previous(); }
                }
            }
            Rectangle {
                width: 42; height: 42; radius: 21; anchors.verticalCenter: parent.verticalCenter
                color: bottomBar.stageRef ? bottomBar.stageRef.accent : ThemeBackend.mauve
                scale: playMa.pressed ? 0.92 : 1.0
                Behavior on scale { SpringAnimation { spring: 6.0; damping: 0.35 } }
                Text { anchors.centerIn: parent; text: (bottomBar.stageRef && bottomBar.stageRef.playing) ? "󰏤" : "󰐊"; font.family: ThemeBackend.iconFont; font.pixelSize: 18; color: bottomBar.stageRef ? bottomBar.stageRef.onAccent : ThemeBackend.crust }
                MouseArea {
                    id: playMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: if (bottomBar.stageRef && bottomBar.stageRef.player) {
                        Sounds.playSfx(bottomBar.stageRef.playing ? "reusables/toggle/sfx.wav" : "reusables/switch/sfx.wav");
                        MprisController.togglePlaying(bottomBar.stageRef.player);
                    }
                }
            }
            Rectangle {
                width: 36; height: 36; radius: 18; anchors.verticalCenter: parent.verticalCenter
                color: nextMa.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                border.width: 1; border.color: bottomBar.stageRef ? bottomBar.stageRef.hairline : ThemeBackend.surface2
                Text { anchors.centerIn: parent; text: "󰒭"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: bottomBar.stageRef ? bottomBar.stageRef.ink : ThemeBackend.text }
                MouseArea {
                    id: nextMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: if (bottomBar.stageRef && bottomBar.stageRef.player && bottomBar.stageRef.player.canGoNext) { Sounds.playSfx("reusables/iconbutton/click.wav"); bottomBar.stageRef.player.next(); }
                }
            }
        }
    }

    // 4B. EQUALIZER TOGGLE PILL (glides to x = 0 when pressed)
    Rectangle {
        id: eqBtn
        x: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? 0 : 148
        anchors.verticalCenter: parent.verticalCenter
        width: 96; height: 36; radius: 18
        z: 4
        color: (bottomBar.stageRef && bottomBar.stageRef.eqOpen)
            ? Qt.rgba(bottomBar.stageRef.accent.r, bottomBar.stageRef.accent.g, bottomBar.stageRef.accent.b, 0.18)
            : (eqBtnMa.containsMouse ? Qt.rgba(1, 1, 1, 0.11) : Qt.rgba(1, 1, 1, 0.06))
        border.width: 1
        border.color: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? Qt.rgba(bottomBar.stageRef.accent.r, bottomBar.stageRef.accent.g, bottomBar.stageRef.accent.b, 0.65) : (bottomBar.stageRef ? bottomBar.stageRef.hairline : ThemeBackend.surface2)
        scale: eqBtnMa.pressed ? 0.94 : 1.0

        Behavior on x            { SpringAnimation { spring: 4.6; damping: 0.34 } }
        Behavior on scale        { SpringAnimation { spring: 6.0; damping: 0.35 } }
        Behavior on color        { ColorAnimation  { duration: 180 } }
        Behavior on border.color { ColorAnimation  { duration: 180 } }

        Row {
            anchors.centerIn: parent; spacing: 6
            Text {
                text: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? "󰁍" : "󰺢"
                font.family: ThemeBackend.iconFont; font.pixelSize: 13
                color: bottomBar.stageRef ? (bottomBar.stageRef.eqOpen ? bottomBar.stageRef.accent : bottomBar.stageRef.inkSoft) : ThemeBackend.text
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: "Equalizer"
                font.family: ThemeBackend.fontFamily; font.pixelSize: 11
                font.weight: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? Font.Medium : Font.Normal
                color: bottomBar.stageRef ? (bottomBar.stageRef.eqOpen ? bottomBar.stageRef.ink : bottomBar.stageRef.inkSoft) : ThemeBackend.text
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        MouseArea {
            id: eqBtnMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: { if (bottomBar.stageRef) bottomBar.stageRef.toggleEq(); }
        }
    }

    // 4C. PRESET STRIP (emerges right of Equalizer pill when eqOpen)
    Rectangle {
        id: presetPill
        x: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? 104 : 68
        anchors.verticalCenter: parent.verticalCenter
        width: 184; height: 36; radius: 18
        opacity: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? ((bottomBar.stageRef.host && bottomBar.stageRef.host.manualEqEnabled) ? 1.0 : 0.45) : 0.0
        scale: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? 1.0 : 0.88
        enabled: (bottomBar.stageRef && bottomBar.stageRef.eqOpen && bottomBar.stageRef.host && bottomBar.stageRef.host.manualEqEnabled) ? true : false
        visible: opacity > 0.01
        z: 2
        color: Qt.rgba(1, 1, 1, 0.05)
        border.width: 1; border.color: bottomBar.stageRef ? bottomBar.stageRef.hairline : ThemeBackend.surface2

        Behavior on x       { SpringAnimation { spring: 4.6; damping: 0.35 } }
        Behavior on scale   { SpringAnimation { spring: 4.6; damping: 0.35 } }
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        Item {
            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 34
            Text { anchors.centerIn: parent; text: "󰅁"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: bottomBar.stageRef ? (pPrevMa.containsMouse ? bottomBar.stageRef.ink : bottomBar.stageRef.inkMuted) : ThemeBackend.text }
            MouseArea { id: pPrevMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (bottomBar.stageRef) bottomBar.stageRef.pickPreset(bottomBar.stageRef.presetIdx - 1); } }
        }

        Item {
            anchors.left: parent.left; anchors.leftMargin: 34
            anchors.right: parent.right; anchors.rightMargin: 34
            anchors.top: parent.top; anchors.bottom: parent.bottom
            Row {
                anchors.centerIn: parent; spacing: 5
                Rectangle {
                    visible: bottomBar.stageRef ? bottomBar.stageRef.customPreset : false
                    width: 5; height: 5; radius: 2.5; anchors.verticalCenter: parent.verticalCenter
                    color: bottomBar.stageRef ? bottomBar.stageRef.accent : ThemeBackend.mauve
                }
                Text {
                    text: bottomBar.stageRef ? (bottomBar.stageRef.customPreset ? "Custom" : I18n.t("music.presets." + bottomBar.stageRef.activePresetName.toLowerCase(), bottomBar.stageRef.activePresetName)) : ""
                    font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.Medium
                    color: bottomBar.stageRef ? bottomBar.stageRef.ink : ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: { if (bottomBar.stageRef) { bottomBar.stageRef.presetMenuOpen = !bottomBar.stageRef.presetMenuOpen; Sounds.playSfx("reusables/clickbutton/click.wav"); } }
                onWheel: (w) => { if (bottomBar.stageRef) { bottomBar.stageRef.pickPreset(bottomBar.stageRef.presetIdx + (w.angleDelta.y > 0 ? -1 : 1)); w.accepted = true; } }
            }
        }

        Item {
            anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 34
            Text { anchors.centerIn: parent; text: "󰅂"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: bottomBar.stageRef ? (pNextMa.containsMouse ? bottomBar.stageRef.ink : bottomBar.stageRef.inkMuted) : ThemeBackend.text }
            MouseArea { id: pNextMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (bottomBar.stageRef) bottomBar.stageRef.pickPreset(bottomBar.stageRef.presetIdx + 1); } }
        }
    }

    // 4D. MORPHING ACTION PILL: [ Select ] in Lyrics mode <-> [ Save / Saved ] in Equalizer mode
    Rectangle {
        id: actionBtn
        x: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? 296 : 254
        width: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? 80 : 84
        height: 36; radius: 18
        anchors.verticalCenter: parent.verticalCenter
        z: 3
        readonly property bool usable: (bottomBar.stageRef && bottomBar.stageRef.host) ? (bottomBar.stageRef.eqOpen ? bottomBar.stageRef.host.manualEqEnabled : (bottomBar.stageRef.host.hasTargetPlayer && !Lyrics.loading)) : false
        readonly property bool highlight: bottomBar.stageRef ? (bottomBar.stageRef.eqOpen && bottomBar.stageRef.eqPending) : false
        opacity: usable ? 1.0 : 0.45
        color: highlight
            ? bottomBar.stageRef.accent
            : (actMa.containsMouse ? Qt.rgba(1, 1, 1, 0.11) : Qt.rgba(1, 1, 1, 0.06))
        border.width: highlight ? 0 : 1
        border.color: bottomBar.stageRef ? bottomBar.stageRef.hairline : ThemeBackend.surface2
        scale: actMa.pressed ? 0.94 : 1.0

        Behavior on x     { SpringAnimation { spring: 4.6; damping: 0.35 } }
        Behavior on width { SpringAnimation { spring: 4.6; damping: 0.35 } }
        Behavior on scale { SpringAnimation { spring: 6.0; damping: 0.35 } }
        Behavior on color { ColorAnimation  { duration: 180 } }

        Row {
            anchors.centerIn: parent; spacing: 5
            Text {
                text: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? (bottomBar.stageRef.eqPending ? "󰆓" : "󰄬") : "󰈔"
                font.family: ThemeBackend.iconFont; font.pixelSize: 13
                color: bottomBar.stageRef ? (actionBtn.highlight ? bottomBar.stageRef.onAccent : (bottomBar.stageRef.eqOpen ? bottomBar.stageRef.inkMuted : bottomBar.stageRef.inkSoft)) : ThemeBackend.text
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: (bottomBar.stageRef && bottomBar.stageRef.eqOpen) ? (bottomBar.stageRef.eqPending ? "Save" : "Saved") : "Select"
                font.family: ThemeBackend.fontFamily; font.pixelSize: 11
                font.weight: actionBtn.highlight ? Font.DemiBold : Font.Normal
                color: bottomBar.stageRef ? (actionBtn.highlight ? bottomBar.stageRef.onAccent : (bottomBar.stageRef.eqOpen ? bottomBar.stageRef.inkMuted : bottomBar.stageRef.inkSoft)) : ThemeBackend.text
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        MouseArea {
            id: actMa; anchors.fill: parent; enabled: actionBtn.usable; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!bottomBar.stageRef) return;
                if (bottomBar.stageRef.eqOpen) {
                    bottomBar.stageRef.saveEq();
                } else {
                    Sounds.playSfx("reusables/clickbutton/click.wav");
                    if (bottomBar.stageRef.host) bottomBar.stageRef.host.openLyricsPicker();
                }
            }
        }
    }
}
