import QtQuick
import "../"
import "../../"

// Word-by-word lyrics (Mo, 2026-12-05): one word alone, centred, the word being sung; it stays until the next word
// replaces it. Plain text, no highlight or effect; a word too long for the room shrinks to fit. Word times come from
// Lyrics.karaokeLines (real word times when the lyrics have them, else spread over the line like the music bar, so
// Thai text without spaces comes as whole phrases). The host subscribes to Lyrics unless `ownSubscription` (a widget).
Item {
    id: root

    property real fontSize: 16
    property string fontFamily: ThemeBackend.fontFamily
    property color color: ThemeBackend.text
    property bool active: visible
    property bool ownSubscription: false
    property bool subscribed: false
    function syncSubscription() {
        const want = ownSubscription && active;
        if (want === subscribed) return;
        subscribed = want;
        if (want) Lyrics.subscribe(); else Lyrics.unsubscribe();
    }
    onOwnSubscriptionChanged: syncSubscription()
    onActiveChanged: syncSubscription()
    Component.onCompleted: syncSubscription()
    Component.onDestruction: if (subscribed) { subscribed = false; Lyrics.unsubscribe(); }

    // a preview can feed its own lines ({ start, text, words: [{ w, t }] }) and time
    property var lines: Lyrics.hasLyrics ? (Lyrics.karaokeLines || []) : []
    property real clockTime: -1
    readonly property real now: clockTime >= 0 ? clockTime : Lyrics.polledPosition

    readonly property int lineIdx: {
        let idx = -1;
        for (let i = 0; i < lines.length; i++) {
            if (now >= Number(lines[i].start || 0)) idx = i; else break;
        }
        return idx;
    }
    // the last word reached: in the line being sung, else the last word of the line before (a line can start a
    // little before its first word)
    readonly property string word: {
        for (let i = lineIdx; i >= 0 && i >= lineIdx - 1; i--) {
            const words = lines[i].words || [];
            for (let j = words.length - 1; j >= 0; j--) if (now >= Number(words[j].t || 0)) return String(words[j].w || "");
        }
        return "";
    }

    Text {
        anchors.fill: parent
        anchors.margins: Math.min(root.fontSize * 0.3, 16)
        visible: root.lines.length > 0 || root.clockTime >= 0
        text: root.word
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        fontSizeMode: Text.Fit
        minimumPixelSize: Math.max(8, Math.round(root.fontSize * 0.35))
        font.family: root.fontFamily
        font.pixelSize: Math.round(root.fontSize)
        font.weight: Font.Medium
        color: root.color
    }

    // nothing to show yet: what the lyrics are doing
    Text {
        anchors.fill: parent
        anchors.margins: Math.min(root.fontSize * 0.3, 16)
        visible: root.lines.length === 0 && root.clockTime < 0
        text: !Lyrics.isMediaActive ? I18n.t("music.nothing_playing")
            : (Lyrics.loading ? I18n.t("music.searching_lyrics") : I18n.t("music.no_lyrics"))
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: root.fontFamily
        font.pixelSize: Math.round(Math.min(root.fontSize * 0.5, 18))
        color: ThemeBackend.subtext0
    }
}
