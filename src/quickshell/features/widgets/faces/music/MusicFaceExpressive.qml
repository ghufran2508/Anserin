import QtQuick
import QtQuick.Layouts
import "../../../../ui"
import "../../../../"

// Expressive Now Playing Desktop Widget (variant "expressive" under "music")
Item {
    id: root
    anchors.fill: parent
    clip: true

    property real minWidth: 210
    property real minHeight: 84
    property real maxWidth: 640
    property real maxHeight: 240
    property real minAspect: 1.8
    property real maxAspect: 4.5
    property bool isRound: false

    readonly property bool isLight: ThemeBackend.isLightTheme
    readonly property var player: MprisController.activePlayer
    readonly property bool playing: Boolean(player && player.isPlaying)
    readonly property string titleText: (player && player.trackTitle) ? String(player.trackTitle) : "Nothing Playing"
    readonly property string artistText: (player && player.trackArtist) ? String(player.trackArtist) : "No active media"
    readonly property real progressFrac: {
        if (!player || !player.length || player.length <= 0) return 0;
        return Math.max(0, Math.min(1, Number(player.position || 0) / Number(player.length)));
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.min(26, Math.max(14, ThemeBackend.clampedBorderRadius + 6))
        color: glassBg.active ? "transparent" : Qt.rgba(ThemeBackend.surface0.r, ThemeBackend.surface0.g, ThemeBackend.surface0.b, root.isLight ? 0.90 : 0.84)
        border.width: 1
        border.color: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.52)
        clip: true

        WallpaperBlur {
            id: glassBg
            z: -1
            anchors.fill: parent
            radius: parent.radius
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.max(10, Math.round(root.height * 0.13))
            spacing: 12

            // Artwork squircle
            Rectangle {
                readonly property int artSz: Math.max(44, Math.min(92, Math.round(root.height * 0.62)))
                Layout.preferredWidth: artSz
                Layout.preferredHeight: artSz
                radius: Math.round(artSz * 0.28)
                color: Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.20)
                clip: true

                ImageBox {
                    anchors.fill: parent
                    source: MprisController.artUrl
                    cornerRadius: parent.radius
                    fillMode: Image.PreserveAspectCrop
                    visible: source !== ""
                }
                Text {
                    anchors.centerIn: parent
                    visible: !MprisController.artUrl || MprisController.artUrl === ""
                    text: "󰎈"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: Math.round(parent.artSz * 0.42)
                    color: ThemeBackend.mauve
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 3

                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 1
                        Text {
                            text: root.titleText
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: Math.max(11, Math.min(18, Math.round(root.height * 0.13)))
                            font.weight: Font.Bold
                            color: ThemeBackend.text
                            elide: Text.ElideRight; Layout.fillWidth: true
                        }
                        Text {
                            text: root.artistText
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: Math.max(9, Math.min(14, Math.round(root.height * 0.105)))
                            color: ThemeBackend.subtext0
                            elide: Text.ElideRight; Layout.fillWidth: true
                        }
                    }

                    // Compact Play/Pause pill
                    Rectangle {
                        width: 30; height: 30; radius: root.playing ? 10 : 15
                        Behavior on radius { SpringAnimation { spring: 9; damping: 0.48 } }
                        color: ThemeBackend.mauve
                        Text {
                            anchors.centerIn: parent
                            text: root.playing ? "󰏤" : "󰐊"
                            font.family: ThemeBackend.iconFont; font.pixelSize: 14
                            color: ThemeBackend.crust
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.player) {
                                Sounds.playSfx("reusables/clickbutton/click.wav", 0.65);
                                MprisController.togglePlaying(root.player);
                            }
                        }
                    }
                }

                // Progress bar
                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: 5
                    height: 4; radius: 2
                    color: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.55)
                    Rectangle {
                        width: parent.width * root.progressFrac
                        height: parent.height; radius: 2
                        color: ThemeBackend.mauve
                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
    }
}
