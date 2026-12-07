import QtQuick
import Quickshell.Widgets
import "../../"
import "."

// The Music page in the night looks: the song, where it is in it, and the three buttons.
Column {
    id: page
    property var hub
    property bool active: false
    readonly property var player: MprisController.activePlayer
    readonly property real total: player && player.lengthSupported ? player.length : 0
    readonly property int bars: 56
    readonly property int lit: total > 0 ? Math.round(Math.min(1, MprisController.livePosition / total) * bars) : 0
    function clock(sec) { sec = Math.max(0, Math.floor(sec)); const h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60), s = String(sec % 60).padStart(2, "0"); return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + s : m + ":" + s; }
    function seek(part) {
        if (!player || !player.canSeek || total <= 0) return;
        if (Lyrics.player === player) Lyrics.noteSeek(part * total);
        player.position = part * total;
        MprisController.livePosition = part * total;
    }

    NightRise {
        height: 148
        ClippingRectangle {
            width: 148; height: 148; radius: 16
            color: Night.veil
            NightIcon { anchors.centerIn: parent; text: "󰝚"; font.pixelSize: 46; color: Night.dim; visible: cover.status !== Image.Ready }
            Image { id: cover; anchors.fill: parent; source: MprisController.artUrl; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(320, 320) }
        }
        Column {
            x: 172; width: parent.width - x
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            NightNum { width: parent.width; size: 34; height: 2 * 40; weight: Font.Medium; wrapMode: Text.Wrap; maximumLineCount: 2; verticalAlignment: Text.AlignBottom; font.letterSpacing: -0.8
                       text: page.player ? MprisController.trackTitle || "Unknown song" : "Nothing playing" }
            NightText { width: parent.width; text: page.player ? MprisController.trackArtist : "Start a song and it shows up here"; color: Night.sub }
        }
    }
    Item { width: 1; height: 34 }
    NightRise {
        turn: 1; height: 96
        opacity: page.total > 0 ? 1 : 0.4
        Row {
            id: wave
            width: parent.width; height: 96
            spacing: (width - page.bars * 4) / (page.bars - 1)
            Repeater {
                model: page.bars
                Rectangle {
                    required property int index
                    readonly property real rnd: Math.abs(Math.sin((index + 3) * 12.9898) * 43758.5453) % 1
                    width: 4; radius: 2
                    height: 96 * (0.18 + 0.82 * Math.pow(Math.max(0, Math.sin(index / (page.bars - 1) * Math.PI)), 0.7) * (0.35 + 0.65 * rnd))
                    anchors.verticalCenter: parent.verticalCenter
                    color: index < page.lit ? Qt.tint(Night.accent, Qt.rgba(1, 1, 1, 0.35)) : Night.hair
                    Behavior on color { ColorAnimation { duration: 200 } }
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: page.total > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
            preventStealing: true
            onPressed: (e) => page.seek(Math.max(0, Math.min(1, e.x / width)))
        }
    }
    NightRise {
        turn: 2; height: 34
        NightText { y: 8; text: page.clock(MprisController.livePosition); font.pixelSize: 13; color: Night.sub; visible: page.total > 0 }
        NightText { y: 8; anchors.right: parent.right; text: page.clock(page.total); font.pixelSize: 13; color: Night.sub; visible: page.total > 0 }
    }
    NightRise {
        turn: 3; height: 76
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 26
            enabled: page.player !== null
            opacity: enabled ? 1 : 0.4
            NightButton { y: 12; width: 52; height: 52; icon: "󰒮"; onClicked: if (page.player && page.player.canGoPrevious) page.player.previous() }
            Rectangle {
                width: 68; height: 68; radius: 34
                y: 4
                color: playArea.containsMouse ? "#ffffff" : Night.text
                scale: playArea.pressed ? 0.92 : playArea.containsMouse ? 1.05 : 1
                Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
                NightIcon { anchors.centerIn: parent; text: MprisController.isPlaying ? "󰏤" : "󰐊"; font.pixelSize: 30; color: Night.ink }
                MouseArea { id: playArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MprisController.togglePlaying(page.player) }
            }
            NightButton { y: 12; width: 52; height: 52; icon: "󰒭"; onClicked: if (page.player && page.player.canGoNext) page.player.next() }
        }
    }
}
