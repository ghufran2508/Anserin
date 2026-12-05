import QtQuick
import "../../../"
import "../../../ui"

// Smart Music's lyrics, drawn the way Classic draws them: Anserin's LyricsView with Classic's settings
// (left-aligned, active line at 44% height, 18px bold, accent active line with word-by-word karaoke,
// click a line to seek), in Smart's ink colours.
Item {
    id: lyricsStage
    property var st: null
    readonly property string look: st && st.host && st.host.lyricsLook ? st.host.lyricsLook : "classic"
    readonly property bool code: look === "code"
    readonly property bool words: look === "words"

    Text {
        visible: !Lyrics.hasLyrics && lyricsStage.look === "classic"
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        wrapMode: Text.WordWrap
        text: lyricsStage.st ? lyricsStage.st.emptyLyricsMsg : ""
        font.family: ThemeBackend.fontFamily
        font.pixelSize: 13
        font.weight: Font.Light
        color: lyricsStage.st ? lyricsStage.st.inkMuted : ThemeBackend.subtext0
    }

    LyricsView {
        anchors.fill: parent
        visible: Lyrics.hasLyrics && lyricsStage.look === "classic"
        alignment: "left"
        centerRatio: 0.44
        wrapMode: Text.WordWrap
        sideMargin: 4
        baseActiveFont: 18
        lineHeight: Math.max(30, baseActiveFont * 1.4)
        lineSpacing: Math.max(6, baseActiveFont * 0.25)
        activeLineColor: lyricsStage.st ? lyricsStage.st.accent : ThemeBackend.mauve
        inactiveLineColor: lyricsStage.st ? lyricsStage.st.ink : ThemeBackend.text
        fontFamily: ThemeBackend.fontFamily
    }

    // the Code look: the song typed as a TypeScript file (loaded only when chosen)
    Loader {
        anchors.fill: parent
        active: lyricsStage.code
        sourceComponent: CodeLyricsView { fontSize: 13 }
    }
    // the Words look: the word being sung, alone
    Loader {
        anchors.fill: parent
        active: lyricsStage.words
        sourceComponent: WordLyricsView { fontSize: 44 }
    }
}
