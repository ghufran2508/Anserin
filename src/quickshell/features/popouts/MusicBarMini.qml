import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../"
import "../../ui"
import "../../ui/expressive"

// Music bar's mini control (Minimal Music laid out horizontally): opens when the capsule is clicked and closes
// the moment the pointer leaves it. Cover, title / artist, Prev / Play-Pause (ExShape circle <-> cookie) / Next,
// the wavy seek line with times, and two lines of lyrics (the line being sung, word by word, then the next one).
// Same dark glass as the capsule; the accent follows the theme. Reads the player only while open.
Item {
    id: mini

    property var player: null
    property bool open: false
    property real panelWidth: Scaler.s(520)
    signal pointerLeft()

    readonly property bool playing: Boolean(player && player.isPlaying)
    readonly property color fillColor: "#090b10"
    readonly property color ink: "#f2f5fb"
    readonly property color inkDim: "#8b92a6"
    readonly property color accent: ThemeBackend.mauve
    readonly property bool lyricsShown: Lyrics.hasLyrics && Lyrics.karaokeLines && Lyrics.karaokeLines.length > 0
    readonly property real pad: Scaler.s(12)
    readonly property real panelHeight: pad * 2 + Scaler.s(48) + Scaler.s(8) + Scaler.s(22)
                                        + (lyricsShown ? Scaler.s(8) + Scaler.s(22) + Scaler.s(2) + Scaler.s(18) : 0)

    implicitWidth: panelWidth
    implicitHeight: panelHeight

    function fileUrl(path) { return path ? (path.startsWith("file://") || path.startsWith("http") ? path : "file://" + path) : ""; }
    function plainTitle(t) { return String(t || "").replace(/^\(\d+\)\s*/, "").replace(/\s+-\s+YouTube$/, "").trim(); }
    function formatTime(sec) {
        sec = Math.max(0, Math.floor(sec || 0));
        const m = Math.floor(sec / 60), s = sec % 60;
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s;
    }

    // position, read 4 times a second while open and playing; held after a seek until the player catches up
    property real pos: 0
    property real seekTarget: -1
    property real seekHoldUntil: 0
    readonly property real length: player ? Math.max(0, Number(player.length || 0)) : 0
    function readPosition() {
        if (!player) { pos = 0; return; }
        const p = Math.max(0, Number(player.position || 0));
        if (seekTarget >= 0 && Date.now() < seekHoldUntil && Math.abs(p - seekTarget) > 1.5) return;
        seekTarget = -1;
        pos = p;
    }
    function seekTo(sec) {
        if (!player || !player.canSeek || length <= 0) return;
        const t = Math.max(0, Math.min(length, sec));
        if (Lyrics.player === player) Lyrics.noteSeek(t);
        player.position = t;
        seekTarget = t;
        seekHoldUntil = Date.now() + 1500;
        pos = t;
        lyricClock = t;
    }
    Connections {
        target: mini.player
        ignoreUnknownSignals: true
        function onPositionChanged() { if (mini.open) mini.readPosition(); }
    }
    Timer {
        interval: 250
        repeat: true
        running: mini.open && mini.player !== null
        onTriggered: {
            if (mini.playing && typeof mini.player.positionChanged === "function") mini.player.positionChanged();
            else mini.readPosition();
        }
    }
    onOpenChanged: if (open) { seekTarget = -1; readPosition(); lyricClock = pos; }

    // the lyrics' own clock, read from the player like the capsule does: Lyrics.currentPosition only moves at
    // line (and real word-time) boundaries, so word-by-word highlighting of lines without word times would stall
    property real lyricClock: 0
    Timer {
        interval: 120
        repeat: true
        running: mini.open && mini.playing && mini.lyricsShown
        onTriggered: {
            if (!mini.player) return;
            const p = Math.max(0, Number(mini.player.position || 0));
            mini.lyricClock = (mini.seekTarget >= 0 && Date.now() < mini.seekHoldUntil) ? mini.pos : p;
        }
    }
    onPlayerChanged: { seekTarget = -1; readPosition(); }

    // the whole panel is the hover area: leaving it closes the mini control
    HoverHandler {
        id: hover
        onHoveredChanged: if (!hovered && mini.open) mini.pointerLeft()
    }

    Rectangle {
        anchors.fill: parent
        radius: Scaler.s(20)
        color: mini.fillColor
    }

    // mini orbs + light wave (Minimal's background), clipped to the rounded panel, faded in once open
    Rectangle { id: backdropMask; anchors.fill: parent; anchors.margins: 1; radius: Scaler.s(19); visible: false; layer.enabled: true }
    Item {
        anchors.fill: parent
        anchors.margins: 1
        opacity: mini.open ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        layer.enabled: visible
        layer.effect: MultiEffect { maskEnabled: true; maskSource: backdropMask }
        MusicBarMiniBackdrop {
            anchors.fill: parent
            running: mini.open
            playing: mini.playing
            accent: mini.accent
            waveLift: Scaler.s(40)    // behind the title, transport and seek line, so the lyrics stay clear (Mo chose B)
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Scaler.s(20)
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(mini.accent.r, mini.accent.g, mini.accent.b, 0.42)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: mini.pad
        spacing: Scaler.s(8)
        opacity: mini.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        // cover, title, transport
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Scaler.s(48)
            spacing: Scaler.s(12)

            Item {
                Layout.preferredWidth: Scaler.s(48)
                Layout.preferredHeight: Scaler.s(48)
                Rectangle { id: coverMask; anchors.fill: parent; radius: Scaler.s(12); visible: false; layer.enabled: true }
                Rectangle {
                    anchors.fill: parent; radius: Scaler.s(12); color: "#1c212c"
                    Text { visible: coverImg.status !== Image.Ready; anchors.centerIn: parent; text: "󰎈"; font.family: ThemeBackend.iconFont; font.pixelSize: Scaler.s(20); color: mini.accent }
                }
                Image {
                    id: coverImg
                    anchors.fill: parent
                    visible: false
                    source: mini.open ? mini.fileUrl(MprisController.artUrl || (mini.player ? mini.player.trackArtUrl || "" : "")) : ""
                    sourceSize.width: 128
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                }
                MultiEffect { anchors.fill: parent; source: coverImg; maskEnabled: true; maskSource: coverMask; visible: coverImg.status === Image.Ready }
                Rectangle { anchors.fill: parent; radius: Scaler.s(12); color: "transparent"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.18) }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Scaler.s(2)
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: mini.player ? mini.plainTitle(mini.player.trackTitle) : ""
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: Scaler.s(14)
                    font.bold: true
                    color: mini.ink
                }
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: mini.player ? String(mini.player.trackArtist || "").trim() : ""
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: Scaler.s(11.5)
                    color: mini.inkDim
                }
            }

            // Prev
            Rectangle {
                Layout.preferredWidth: Scaler.s(34)
                Layout.preferredHeight: Scaler.s(34)
                radius: prevMa.pressed ? Scaler.s(10) : width / 2
                Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                color: prevMa.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)
                opacity: mini.player && mini.player.canGoPrevious ? 1 : 0.4
                Text { anchors.centerIn: parent; text: "󰒮"; font.family: ThemeBackend.iconFont; font.pixelSize: Scaler.s(15); color: mini.ink }
                MouseArea {
                    id: prevMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: Boolean(mini.player && mini.player.canGoPrevious)
                    onClicked: { Sounds.playSfx("reusables/iconbutton/click.wav"); mini.player.previous(); }
                }
            }

            // Play / Pause
            Item {
                Layout.preferredWidth: Scaler.s(44)
                Layout.preferredHeight: Scaler.s(44)
                scale: playMa.pressed ? 0.9 : (playMa.containsMouse ? 1.05 : 1.0)
                Behavior on scale { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                ExShape {
                    anchors.fill: parent
                    shape: mini.playing ? "cookie" : "circle"
                    lobes: 8
                    color: mini.accent
                    NumberAnimation on spin {
                        from: 0; to: 360; duration: 18000
                        loops: Animation.Infinite
                        running: mini.open && mini.playing
                    }
                }
                Text {
                    anchors.centerIn: parent
                    text: mini.playing ? "󰏤" : "󰐊"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: Scaler.s(19)
                    color: (0.2126 * mini.accent.r + 0.7152 * mini.accent.g + 0.0722 * mini.accent.b) > 0.52 ? "#0a1014" : "#ffffff"
                }
                MouseArea {
                    id: playMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (!mini.player) return;
                        Sounds.playSfx(mini.playing ? "reusables/toggle/sfx.wav" : "reusables/switch/sfx.wav");
                        MprisController.togglePlaying(mini.player);
                    }
                }
            }

            // Next
            Rectangle {
                Layout.preferredWidth: Scaler.s(34)
                Layout.preferredHeight: Scaler.s(34)
                radius: nextMa.pressed ? Scaler.s(10) : width / 2
                Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                color: nextMa.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)
                opacity: mini.player && mini.player.canGoNext ? 1 : 0.4
                Text { anchors.centerIn: parent; text: "󰒭"; font.family: ThemeBackend.iconFont; font.pixelSize: Scaler.s(15); color: mini.ink }
                MouseArea {
                    id: nextMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: Boolean(mini.player && mini.player.canGoNext)
                    onClicked: { Sounds.playSfx("reusables/iconbutton/click.wav"); mini.player.next(); }
                }
            }
        }

        // seek line + times
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Scaler.s(22)
            spacing: Scaler.s(10)
            Text { text: mini.formatTime(mini.pos); font.family: ThemeBackend.fontFamily; font.pixelSize: Scaler.s(10.5); color: mini.inkDim }
            WavySeekBar {
                id: seekBar
                Layout.fillWidth: true
                Layout.preferredHeight: Scaler.s(22)
                from: 0
                to: Math.max(1, mini.length)
                playing: mini.playing
                active: mini.open
                waveColor: mini.accent
                trackAlpha: 0.28
                enabled: Boolean(mini.player && mini.player.canSeek && mini.length > 0)
                onMoved: (v) => mini.seekTo(v)
            }
            // WavySeekBar writes `value` itself while pressed; keep it on the player afterwards
            Binding {
                target: seekBar
                property: "value"
                value: mini.pos
                when: !seekBar.isDragging
                restoreMode: Binding.RestoreNone
            }
            Text { text: mini.formatTime(mini.length); font.family: ThemeBackend.fontFamily; font.pixelSize: Scaler.s(10.5); color: mini.inkDim }
        }

        // two lines of lyrics, word by word exactly as the capsule draws them (the word being sung bold white,
        // sung words light, the rest dim), then the next line faint
        Column {
            id: lyricRows
            visible: mini.lyricsShown
            Layout.fillWidth: true
            spacing: Scaler.s(2)
            readonly property var lines: mini.lyricsShown ? (Lyrics.karaokeLines || []) : []
            readonly property real pos: mini.lyricClock
            readonly property int cur: {
                let idx = -1;
                for (let i = 0; i < lines.length; i++) {
                    if (pos >= Number(lines[i].start || 0)) idx = i;
                    else break;
                }
                return idx;
            }
            function esc(t) { return String(t || "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;"); }
            readonly property string curHtml: {
                const ln = cur >= 0 ? lines[cur] : null;
                if (!ln) return "<font color='#7c8396'>♪</font>";
                const words = ln.words || [];
                if (words.length > 1) {
                    let w = 0;
                    for (let j = 0; j < words.length; j++) if (pos >= Number(words[j].t || 0)) w = j;
                    let out = "";
                    for (let j = 0; j < words.length; j++) {
                        if (j > 0) out += " ";
                        const tok = esc(words[j].w);
                        if (j === w) out += "<font color='#ffffff'><b>" + tok + "</b></font>";
                        else if (j < w) out += "<font color='#aeb5c7'>" + tok + "</font>";
                        else out += "<font color='#7c8396'>" + tok + "</font>";
                    }
                    return out;
                }
                const one = words.length === 1 ? String(words[0].w || "") : String(ln.text || "");
                return "<font color='#ffffff'><b>" + esc(one !== "" ? one : "♪") + "</b></font>";
            }
            readonly property string nextText: cur + 1 < lines.length ? (String(lines[cur + 1].text || "") || "♪") : ""

            Text {
                width: parent.width
                height: Scaler.s(22)
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                maximumLineCount: 1
                textFormat: Text.StyledText
                text: lyricRows.curHtml
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Scaler.s(15)
            }
            Text {
                width: parent.width
                height: Scaler.s(18)
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                maximumLineCount: 1
                text: lyricRows.nextText
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Scaler.s(12)
                color: mini.ink
                opacity: 0.4
            }
        }
    }
}
