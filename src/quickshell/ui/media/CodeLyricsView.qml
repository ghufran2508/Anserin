import QtQuick
import "../"
import "../../"
import "CodeLyrics.js" as Code

// Code Lyrics: the song being written as a TypeScript file in a plain code editor (Mo's concept, 2026-12-05). Each
// sung line is typed as a statement (CodeLyrics.js) across the line's time, with the caret, the current-line bar,
// line numbers, a suggestion box while a name is typed, inlay hints and squiggles; long lines wrap like an
// editor's soft wrap. Just the code: no tab, path or status bar (Mo, 2026-12-05). No glow or blur. Timing is per
// line (the free lyrics only have line times). No box unless showBox. The host subscribes to Lyrics; this view only reads it. Typing and the caret blink stop while it is hidden (`active`).
Item {
    id: root

    property real fontSize: 14
    property string fontFamily: ThemeBackend.fontFamily
    property bool active: visible
    // the editor's box behind the code: off (just the code, Mo 2026-12-05); a desktop widget can turn it on
    property bool showBox: false
    property color background: Qt.alpha(ThemeBackend.crust, 0.55)
    property real radius: fontSize
    // true when nothing else around it keeps Lyrics fetching (a desktop widget, the preview)
    property bool ownSubscription: false
    property bool subscribed: false
    function syncSubscription() {
        const want = ownSubscription && active;
        if (want === subscribed) return;
        subscribed = want;
        if (want) Lyrics.subscribe(); else Lyrics.unsubscribe();
    }
    onOwnSubscriptionChanged: syncSubscription()
    Component.onCompleted: { syncSubscription(); resync(); }
    Component.onDestruction: if (subscribed) { subscribed = false; Lyrics.unsubscribe(); }

    // what it shows: the real song by default; a preview can feed its own lines and clock (clockTime >= 0)
    readonly property var player: Lyrics.player
    property var lines: Lyrics.hasLyrics ? Lyrics.lyrics : []
    property string title: Lyrics.trackTitle
    property string artist: Lyrics.trackArtist
    property bool playing: Boolean(player && player.isPlaying)
    property real clockTime: -1
    property string note: !Lyrics.isMediaActive ? I18n.t("music.nothing_playing")
                        : (Lyrics.loading ? I18n.t("music.searching_lyrics") : I18n.t("music.no_lyrics"))

    readonly property var doc: Code.build(lines, title, lines.length > 0 ? "" : note)

    readonly property var syntax: ({
        kw: String(ThemeBackend.mauve), fn: String(ThemeBackend.blue), obj: String(ThemeBackend.text),
        arg: String(ThemeBackend.subtext1), str: String(ThemeBackend.green), num: String(ThemeBackend.peach),
        punc: String(ThemeBackend.overlay2), com: String(ThemeBackend.overlay1), hint: String(ThemeBackend.overlay1)
    })
    property FontMetrics metrics: FontMetrics { font.family: root.fontFamily; font.pixelSize: Math.round(root.fontSize) }
    readonly property real rowH: Math.round(fontSize * 1.65)
    readonly property real indentW: metrics.advanceWidth("  ")
    readonly property real gutterW: metrics.advanceWidth("000") + fontSize * 1.6

    // ---------- the clock ----------
    // Typing follows a smooth clock of its own (on the lyrics' time, like Lyrics.polledPosition): it counts on between
    // the player's position samples, ignores small jitter and a single backward sample, and only jumps on a real seek.
    // Every line is typed from this clock, so normal playback never skips a line or drops one in whole.
    property real syncClock: 0
    property double syncWall: 0
    property real pendingBack: -1
    property real clock: 0
    readonly property real now: clockTime >= 0 ? clockTime : clock
    function estimate(wall) { return playing ? syncClock + (wall - syncWall) / 1000 : syncClock; }
    function jumpTo(t) { syncClock = t; syncWall = Date.now(); pendingBack = -1; clock = t; }
    function sample(t) {
        const wall = Date.now(), est = estimate(wall);
        if (t < est - 0.35) {
            // backward: a seek only if the next sample agrees, else player jitter
            if (pendingBack < 0 || Math.abs(t - pendingBack) > 1.0) { pendingBack = t; return; }
        }
        pendingBack = -1;
        syncClock = Math.abs(t - est) < 0.35 ? est + (t - est) * 0.3 : t;
        syncWall = wall;
        clock = syncClock;
    }
    function resync() {
        if (clockTime >= 0 || !player) return;
        if (typeof player.positionChanged === "function") player.positionChanged();
        jumpTo(Number(player.position || 0) + Lyrics.lead);
    }
    Connections {
        target: Lyrics
        enabled: root.active && root.clockTime < 0
        function onPolledPositionChanged() { root.sample(Lyrics.polledPosition); }
    }
    onPlayingChanged: { syncClock = estimate(Date.now()); syncWall = Date.now(); clock = syncClock; }
    onActiveChanged: { syncSubscription(); if (active) resync(); }
    onDocChanged: { resync(); codeArea.returnToCaret(); }
    // 30 times a second while a line is being typed; between lines the position samples move the clock
    Timer {
        interval: 33
        repeat: true
        running: root.active && root.playing && root.clockTime < 0 && root.typingNow
        onTriggered: root.clock = root.estimate(Date.now())
    }

    // ---------- typing ----------
    // Each line gets a typing window: it starts at the line's time (or when the line before finishes, so lines
    // sung back to back are typed one after another) and lasts about 75% of the line's time, faster for short lines.
    readonly property var schedule: {
        const out = [];
        let free = -Infinity;
        for (let i = 0; i < lines.length; i++) {
            const t0 = Number(lines[i].time || 0);
            const gap = i + 1 < lines.length ? Number(lines[i + 1].time) - t0 : 4;
            let chars = 0;
            for (const r of doc.lyricRows[i] || []) chars += doc.rows[r].typeLen;
            const start = Math.max(t0, free);
            const dur = Math.max(0.25, Math.min(Math.max(0.25, gap * 0.75 - (start - t0)), chars * 0.05 + 0.2));
            out.push({ start: start, dur: dur, chars: chars });
            free = start + dur;
        }
        return out;
    }
    readonly property int cur: {
        let idx = -1;
        for (let i = 0; i < schedule.length; i++) {
            if (now >= schedule[i].start) idx = i; else break;
        }
        return idx;
    }
    readonly property var seq: cur >= 0 && doc.lyricRows[cur] ? doc.lyricRows[cur] : []
    readonly property real typed: cur >= 0 ? schedule[cur].chars * Math.max(0, Math.min(1, (now - schedule[cur].start) / schedule[cur].dur)) : 0
    readonly property bool typingNow: cur >= 0 && typed < schedule[cur].chars
    readonly property int typedInt: Math.floor(typed)
    function partial(i) {
        let off = 0;
        for (const r of seq) { if (r === i) break; off += doc.rows[r].typeLen; }
        return Math.max(0, Math.min(doc.rows[i].typeLen, typedInt - off));
    }
    function rowTyped(i) {
        const r = doc.rows[i];
        if (r.lyric === -1 || r.lyric < cur) return r.typeLen;
        return r.lyric > cur ? -1 : partial(i);
    }
    readonly property int caretRow: {
        if (cur < 0 || seq.length === 0) return doc.introRow;
        for (const r of seq) if (partial(r) < doc.rows[r].typeLen) return r;
        return seq[seq.length - 1];
    }
    readonly property int caretTyped: caretRow >= 0 ? rowTyped(caretRow) : 0
    readonly property var caretTok: caretRow >= 0 ? Code.tokenAt(doc.rows[caretRow], caretTyped) : null
    readonly property string word: caretRow >= 0 ? Code.lastWord(doc.rows[caretRow], caretTyped) : ""

    property bool caretOn: true
    Timer {
        interval: 530
        repeat: true
        running: root.active && !root.typingNow
        onRunningChanged: root.caretOn = true
        onTriggered: root.caretOn = !root.caretOn
    }

    function seekTo(i) {
        const r = doc.rows[i];
        if (!r || r.lyric < 0 || !lines[r.lyric] || clockTime >= 0) return;
        const p = Lyrics.player;
        if (!p || !p.canSeek) return;
        const t = Math.max(0, Number(lines[r.lyric].time) - Lyrics.lead);
        Lyrics.noteSeek(t);
        p.position = t;
    }

    // ---------- the editor ----------
    // just the code: line numbers, the current line's bar, the rows (soft-wrapped) and the suggestion box
    Rectangle { visible: root.showBox; anchors.fill: parent; radius: root.radius; color: root.background; border.width: 1; border.color: Qt.alpha(ThemeBackend.surface1, 0.6) }

    WheelHandler {
        target: null
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (event) => {
            const d = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
            if (d !== 0) codeArea.scrollBy(d);
        }
    }
    TapHandler {
        target: null
        acceptedButtons: Qt.RightButton
        onTapped: codeArea.returnToCaret()
    }

    Item {
        id: codeArea
        anchors.fill: parent
        anchors.topMargin: root.fontSize * 0.6
        anchors.bottomMargin: root.fontSize * 0.6
        clip: true

        // the row with the caret (rows are rebuilt when the song changes, hence `built`)
        property int built: 0
        readonly property Item caretItem: built >= 0 && root.caretRow >= 0 ? rowsRepeater.itemAt(root.caretRow) : null
        readonly property real caretY: caretItem ? caretItem.y + caretItem.caretPoint.y : 0
        // like an editor: the page stays put until the caret passes 60% of the height, then follows it
        readonly property real scrollY: Math.min(root.rowH * 0.4, height * 0.6 - (caretY + root.rowH / 2))
        // the wheel scrolls back through what was typed (never past the caret); like Classic lyrics it follows the
        // caret again after 4 s without scrolling, on a right click, or once scrolled back down to it
        property bool userScrolling: false
        property real userY: 0
        function scrollBy(delta) {
            const from = userScrolling ? userY : scrollY;
            const y = Math.max(scrollY, Math.min(Math.max(scrollY, root.rowH * 0.4), from + delta / 120 * root.rowH * 2));
            if (y <= scrollY + 0.5) { returnToCaret(); return; }
            userY = y;
            userScrolling = true;
            resumeTimer.restart();
        }
        function returnToCaret() { userScrolling = false; resumeTimer.stop(); }
        Timer { id: resumeTimer; interval: 4000; onTriggered: codeArea.returnToCaret() }
        property real shownY: userScrolling ? userY : scrollY
        Behavior on shownY { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

        Item {
            id: page
            y: codeArea.shownY
            width: codeArea.width
            height: rowsColumn.height

            // the current line's bar, over all its wrapped pieces
            Rectangle {
                visible: codeArea.caretItem !== null
                y: codeArea.caretItem ? codeArea.caretItem.y : 0
                width: parent.width
                height: codeArea.caretItem ? codeArea.caretItem.height : root.rowH
                color: Qt.alpha(ThemeBackend.surface1, 0.32)
            }

            Column {
                id: rowsColumn
                width: parent.width
                Repeater {
                    id: rowsRepeater
                    model: root.doc.rows
                    onItemAdded: codeArea.built++
                    delegate: CodeLyricsRow {
                        required property var modelData
                        required property int index
                        width: rowsColumn.width
                        view: root
                        row: modelData
                        number: index + 1
                        typed: root.rowTyped(index)
                        visible: typed > 0 || index === root.caretRow
                        caretHere: index === root.caretRow
                        caretOn: root.caretOn
                        word: root.word
                    }
                }
            }

            // the suggestion box while a name is being typed
            CodeLyricsSuggest {
                view: root
                tok: root.caretTok
                readonly property var at: codeArea.caretItem ? codeArea.caretItem.tokPoint : null
                x: at ? Math.max(0, Math.min(page.width - width, at.x - root.fontSize * 1.9)) : 0
                y: at && codeArea.caretItem ? codeArea.caretItem.y + at.y + root.rowH + 2 : 0
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: (m) => {
                    const it = rowsColumn.childAt(m.x, m.y);
                    for (let i = 0; i < rowsRepeater.count; i++) if (rowsRepeater.itemAt(i) === it) { root.seekTo(i); return; }
                }
            }
        }
    }
}
