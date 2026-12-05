import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../ui"

// Minimal Music's Lyrics page: Anserin's LyricsView (as Classic draws it, left-aligned, click a line to seek),
// with the same "nothing playing / searching / no lyrics" states as Classic.
Item {
    id: lyr
    property var st: null
    readonly property string look: st && st.host && st.host.lyricsLook ? st.host.lyricsLook : "classic"
    readonly property bool code: look === "code"
    readonly property bool words: look === "words"

    LyricsView {
        anchors.fill: parent
        visible: Lyrics.hasLyrics && lyr.look === "classic"
        alignment: "left"
        centerRatio: 0.44
        wrapMode: Text.WordWrap
        sideMargin: 6
        baseActiveFont: 18
        lineHeight: Math.max(30, baseActiveFont * 1.4)
        lineSpacing: Math.max(6, baseActiveFont * 0.25)
        activeLineColor: lyr.st ? lyr.st.cAccent : ThemeBackend.mauve
        inactiveLineColor: lyr.st ? lyr.st.cText : ThemeBackend.text
        fontFamily: ThemeBackend.fontFamily
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 6
        visible: !Lyrics.hasLyrics && lyr.look === "classic"

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "󰎈"
            font.family: ThemeBackend.iconFont
            font.pixelSize: 28
            color: lyr.st ? lyr.st.cText : ThemeBackend.text
            opacity: 0.72
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: {
                if (!lyr.st || !lyr.st.hasTrack) return I18n.t("music.nothing_playing");
                if (Lyrics.loading) return I18n.t("music.searching_lyrics");
                return I18n.t("music.no_lyrics");
            }
            font.family: ThemeBackend.fontFamily
            font.weight: Font.DemiBold
            font.pixelSize: 12
            color: lyr.st ? lyr.st.cSubtext : ThemeBackend.subtext0
        }
    }

    // the Code look: the song typed as a TypeScript file (loaded only when chosen)
    Loader {
        anchors.fill: parent
        active: lyr.code
        sourceComponent: CodeLyricsView { fontSize: 13 }
    }
    // the Words look: the word being sung, alone
    Loader {
        anchors.fill: parent
        active: lyr.words
        sourceComponent: WordLyricsView { fontSize: 44 }
    }
}
