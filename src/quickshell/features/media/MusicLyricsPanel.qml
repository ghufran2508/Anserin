import QtQuick
import QtQuick.Layouts
import "../../"
import "../../ui"

Item {
    id: lyricsView
    property var hostRoot: null
    property int sectionIndex: 0

    function s(v) { return hostRoot ? hostRoot.s(v) : Scaler.s(v); }
    readonly property string look: hostRoot && hostRoot.lyricsLook ? hostRoot.lyricsLook : "classic"
    readonly property bool code: look === "code"
    readonly property bool words: look === "words"

    // Equalizer is to its left, Audio to its right
    x: sectionIndex === 1 ? 0 : (sectionIndex === 2 ? -parent.width - s(24) : parent.width + s(24))
    opacity: sectionIndex === 1 ? 1.0 : 0.0
    visible: opacity > 0.0
    clip: true

    Behavior on x { NumberAnimation { duration: 420; easing.type: Easing.OutQuart } }
    Behavior on opacity { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

    LyricsView {
        id: popupLyricsViewport
        objectName: "music-lyrics"
        alignment: (lyricsView.hostRoot && lyricsView.hostRoot.appearance === "original") ? "left" : "center"
        centerRatio: (lyricsView.hostRoot && lyricsView.hostRoot.appearance === "m3") ? .5 : .44
        wrapMode: (lyricsView.hostRoot && lyricsView.hostRoot.appearance === "m3") ? Text.WrapAtWordBoundaryOrAnywhere : Text.WordWrap
        anchors.fill: parent
        visible: Lyrics.hasLyrics && lyricsView.look === "classic"
        sideMargin: lyricsView.s(4)
        baseActiveFont: lyricsView.s((lyricsView.hostRoot && lyricsView.hostRoot.appearance === "m3") ? 16 : 18)
        lineHeight: Math.max(lyricsView.s(30), baseActiveFont * 1.4)
        lineSpacing: Math.max(lyricsView.s(6), baseActiveFont * 0.25)
        activeLineColor: ThemeBackend.mauve || (lyricsView.hostRoot ? lyricsView.hostRoot.dynamicTextColor : ThemeBackend.text)
        inactiveLineColor: ThemeBackend.text || "#cdd6f4"
        fontFamily: ThemeBackend.fontFamily
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: lyricsView.s(6)
        visible: !Lyrics.hasLyrics && lyricsView.look === "classic"
        z: 5

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "󰎈"
            font.family: "Iosevka Nerd Font"
            font.pixelSize: lyricsView.s(28)
            color: lyricsView.hostRoot ? lyricsView.hostRoot.dynamicTextColor : ThemeBackend.text
            opacity: 0.75
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: {
                if (!lyricsView.hostRoot || !lyricsView.hostRoot.hasTargetPlayer || !lyricsView.hostRoot.targetPlayer.trackTitle) return I18n.t("music.nothing_playing");
                if (Lyrics.loading) return I18n.t("music.searching_lyrics");
                return I18n.t("music.no_lyrics");
            }
            font.family: ThemeBackend.fontFamily
            font.weight: Font.DemiBold
            font.pixelSize: lyricsView.s(12)
            color: ThemeBackend.subtext0 || "#a6adc8"
        }
    }

    // the Code look: the song typed as a TypeScript file (loaded only when chosen)
    Loader {
        anchors.fill: parent
        active: lyricsView.code
        sourceComponent: CodeLyricsView { fontSize: lyricsView.s(13) }
    }
    // the Words look: the word being sung, alone
    Loader {
        anchors.fill: parent
        active: lyricsView.words
        sourceComponent: WordLyricsView { fontSize: lyricsView.s(40) }
    }
}
