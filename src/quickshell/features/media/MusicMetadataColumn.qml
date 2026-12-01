import QtQuick
import QtQuick.Layouts
import "../../"
import "../../ui"

ColumnLayout {
    id: metadataColumn
    property var hostRoot: null
    objectName: "music-metadata"

    function s(v) { return hostRoot ? hostRoot.s(v) : Scaler.s(v); }

    function startMarqueeIfNeeded() {
        if (titleTextMain.implicitWidth > titleClipRect.width) {
            marqueeContainer.x = 0;
            titleAnim.restart();
        }
    }

    function stopMarquee() {
        titleAnim.stop();
        marqueeContainer.x = 0;
    }

    spacing: s(12)

    ColumnLayout {
        id: titleMetadata
        objectName: "music-title-block"
        Layout.fillWidth: true
        z: 1
        spacing: metadataColumn.s(6)
        opacity: metadataColumn.hostRoot ? metadataColumn.hostRoot.introText : 1.0
        transform: Translate { x: metadataColumn.s(25) * (1 - (metadataColumn.hostRoot ? metadataColumn.hostRoot.introText : 1.0)) }

        Item {
            id: titleClipRect
            objectName: "music-title-viewport"
            Layout.minimumWidth: 0
            onWidthChanged: {
                if (metadataColumn.hostRoot && metadataColumn.hostRoot.active && titleTextMain.implicitWidth > width) {
                    marqueeContainer.x = 0;
                    titleAnim.restart();
                } else {
                    titleAnim.stop();
                    marqueeContainer.x = 0;
                }
            }
            Layout.fillWidth: true
            Layout.preferredHeight: metadataColumn.s(25)
            clip: true

            property int marqueeSpacing: metadataColumn.s(50)

            Item {
                id: marqueeContainer
                height: parent.height

                Row {
                    spacing: titleClipRect.marqueeSpacing
                    Text {
                        id: titleTextMain
                        text: (metadataColumn.hostRoot && metadataColumn.hostRoot.targetPlayer && metadataColumn.hostRoot.targetPlayer.trackTitle !== "") ? metadataColumn.hostRoot.targetPlayer.trackTitle : I18n.t("music.nothing_playing")
                        color: metadataColumn.hostRoot ? metadataColumn.hostRoot.dynamicTextColor : ThemeBackend.text
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: metadataColumn.s(19)
                        font.bold: true
                        Behavior on color { ColorAnimation { duration: 600 } }

                        onTextChanged: {
                            marqueeContainer.x = 0;
                            if (implicitWidth > titleClipRect.width && metadataColumn.hostRoot && metadataColumn.hostRoot.active) {
                                titleAnim.restart();
                            } else {
                                titleAnim.stop();
                            }
                        }
                    }
                    Text {
                        id: titleTextClone
                        text: titleTextMain.text
                        color: metadataColumn.hostRoot ? metadataColumn.hostRoot.dynamicTextColor : ThemeBackend.text
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: metadataColumn.s(19)
                        font.bold: true
                        visible: titleTextMain.implicitWidth > titleClipRect.width
                    }
                }

                SequentialAnimation on x {
                    id: titleAnim
                    loops: Animation.Infinite
                    running: metadataColumn.hostRoot ? (metadataColumn.hostRoot.active && titleTextMain.implicitWidth > titleClipRect.width) : false

                    PauseAnimation { duration: 3000 }
                    NumberAnimation {
                        from: 0
                        to: -(titleTextMain.implicitWidth + titleClipRect.marqueeSpacing)
                        duration: (titleTextMain.implicitWidth + titleClipRect.marqueeSpacing) * 25
                    }
                    PropertyAction { target: marqueeContainer; property: "x"; value: 0 }
                }
            }
        }

        Text {
            text: (metadataColumn.hostRoot && metadataColumn.hostRoot.targetPlayer && metadataColumn.hostRoot.targetPlayer.trackArtist) ? I18n.t("music.by_artist", { "artist": metadataColumn.hostRoot.targetPlayer.trackArtist }) : I18n.t("music.by_artist", { "artist": I18n.t("music.unknown_artist") })
            color: metadataColumn.hostRoot ? metadataColumn.hostRoot.dynamicTextColor : ThemeBackend.text
            font.family: ThemeBackend.fontFamily
            font.pixelSize: metadataColumn.s(13.5)
            font.bold: true
            elide: Text.ElideRight
            maximumLineCount: 1
            Layout.fillWidth: true
            Layout.preferredHeight: metadataColumn.s(18)
        }

        GridLayout {
            columns: (metadataColumn.hostRoot && metadataColumn.hostRoot.appearance === "m3") ? 1 : 2
            columnSpacing: metadataColumn.s(9)
            rowSpacing: metadataColumn.s(6)
            ClickButton {
                id: devicePill
                Layout.preferredHeight: metadataColumn.s(22)
                cornerRadius: ThemeBackend.borderRadius
                horizontalPadding: metadataColumn.s(10)
                buttonText: ((metadataColumn.hostRoot && metadataColumn.hostRoot.activeDeviceIcon) || "󰓃") + " " + ((metadataColumn.hostRoot && metadataColumn.hostRoot.activeDeviceName) || I18n.t("music.speaker"))
                textFontSize: metadataColumn.s(11.5)
                accentColor: ThemeBackend.surface0 || "#313244"
                textColor: ThemeBackend.text || "#cdd6f4"
            }
            Dropdown {
                id: sourceDropdown
                visible: metadataColumn.hostRoot ? (metadataColumn.hostRoot.playerList.length >= 2) : false
                Layout.preferredHeight: metadataColumn.s(22)
                implicitHeight: metadataColumn.s(22)
                implicitWidth: metadataColumn.s(140)
                cornerRadius: ThemeBackend.borderRadius
                options: metadataColumn.hostRoot ? metadataColumn.hostRoot.playerOptions : []
                currentIndex: metadataColumn.hostRoot ? metadataColumn.hostRoot.currentPlayerIndex : 0
                fontPixelSize: metadataColumn.s(11.5)
                iconSize: metadataColumn.s(12)
                accentColor: ThemeBackend.mauve || "#cba6f7"
                baseColor: ThemeBackend.surface0 || "#313244"
                hoverColor: ThemeBackend.surface1 || "#45475a"
                dropdownColor: ThemeBackend.surface0
                borderColor: Qt.alpha(ThemeBackend.surface2 || "#585b70", 0.6)
                textColor: ThemeBackend.text || "#cdd6f4"
                activeTextColor: ThemeBackend.crust || "#11111b"
                onValueChanged: (index, value) => {
                    if (metadataColumn.hostRoot) metadataColumn.hostRoot.selectPlayerByIndex(index);
                }
            }
            ClickButton {
                id: sourcePill
                visible: metadataColumn.hostRoot ? (metadataColumn.hostRoot.playerList.length < 2) : true
                Layout.preferredHeight: metadataColumn.s(22)
                cornerRadius: ThemeBackend.borderRadius
                horizontalPadding: metadataColumn.s(10)
                buttonText: I18n.t("music.via_source", { "source": (metadataColumn.hostRoot && metadataColumn.hostRoot.targetPlayer) ? (metadataColumn.hostRoot.targetPlayer.identity || metadataColumn.hostRoot.targetPlayer.desktopEntry || "Media") : I18n.t("music.offline") })
                textFontSize: metadataColumn.s(11.5)
                accentColor: ThemeBackend.surface0 || "#313244"
                textColor: ThemeBackend.subtext0 || "#9399b2"
            }
        }
    }

    ColumnLayout {
        id: seekColumn
        Layout.fillWidth: true
        Layout.topMargin: -metadataColumn.s(6)
        spacing: metadataColumn.s(2)
        opacity: metadataColumn.hostRoot ? metadataColumn.hostRoot.introControls : 1.0
        transform: Translate { x: metadataColumn.s(18) * (1 - (metadataColumn.hostRoot ? metadataColumn.hostRoot.introControls : 1.0)); y: metadataColumn.s(9) * (1 - (metadataColumn.hostRoot ? metadataColumn.hostRoot.introControls : 1.0)) }

        WavySeekBar {
            id: progBar
            objectName: "music-seek"
            Layout.fillWidth: true
            Layout.preferredHeight: metadataColumn.s(50)
            Layout.topMargin: -metadataColumn.s(16)
            Layout.bottomMargin: -metadataColumn.s(2)
            Layout.alignment: Qt.AlignVCenter
            from: 0.0
            to: (metadataColumn.hostRoot && metadataColumn.hostRoot.targetPlayer) ? metadataColumn.hostRoot.targetPlayer.length : 100.0
            value: metadataColumn.hostRoot ? metadataColumn.hostRoot.currentLivePosition : 0
            playing: (metadataColumn.hostRoot && metadataColumn.hostRoot.targetPlayer) ? metadataColumn.hostRoot.targetPlayer.isPlaying : false
            waveColor: ThemeBackend.mauve || "#cba6f7"

            property bool seekPending: false

            Timer {
                id: seekTimer
                interval: 1000
                onTriggered: progBar.seekPending = false
            }

            Connections {
                target: metadataColumn.hostRoot ? metadataColumn.hostRoot.targetPlayer : null
                function onPositionChanged() {
                    if (!metadataColumn.hostRoot || !metadataColumn.hostRoot.active) return;
                    if (!progBar.isDragging && !progBar.seekPending && metadataColumn.hostRoot.targetPlayer) {
                        progBar.value = metadataColumn.hostRoot.targetPlayer.position;
                    }
                }
            }

            onMoved: val => {
                if (metadataColumn.hostRoot && metadataColumn.hostRoot.targetPlayer && metadataColumn.hostRoot.targetPlayer.canSeek) {
                    progBar.seekPending = true;
                    seekTimer.restart();
                    progBar.value = val;
                    metadataColumn.hostRoot.seekTo(val);
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: metadataColumn.hostRoot ? metadataColumn.hostRoot.formatTime(metadataColumn.hostRoot.currentLivePosition) : "0:00"
                color: metadataColumn.hostRoot ? metadataColumn.hostRoot.dynamicTextColor : ThemeBackend.text
                font.family: ThemeBackend.fontFamily
                font.bold: true
                font.pixelSize: metadataColumn.s(12)
                Behavior on color { ColorAnimation { duration: 600 } }
            }
            Item { Layout.fillWidth: true }
            Text {
                text: metadataColumn.hostRoot ? metadataColumn.hostRoot.formatTime(metadataColumn.hostRoot.targetPlayer ? metadataColumn.hostRoot.targetPlayer.length : 0) : "0:00"
                color: metadataColumn.hostRoot ? metadataColumn.hostRoot.dynamicTextColor : ThemeBackend.text
                font.family: ThemeBackend.fontFamily
                font.bold: true
                font.pixelSize: metadataColumn.s(12)
                Behavior on color { ColorAnimation { duration: 600 } }
            }
        }
    }

    RowLayout {
        id: transportRow
        Layout.alignment: Qt.AlignHCenter
        spacing: metadataColumn.s(18)
        opacity: metadataColumn.hostRoot ? metadataColumn.hostRoot.introControls : 1.0
        transform: Translate { y: metadataColumn.s(18) * (1 - (metadataColumn.hostRoot ? metadataColumn.hostRoot.introControls : 1.0)) }

        IconButton {
            id: prevMediaBtn
            objectName: "music-previous"
            Layout.preferredWidth: metadataColumn.s(32)
            Layout.preferredHeight: metadataColumn.s(32)
            cornerRadius: ThemeBackend.borderRadius
            buttonIcon: "󰒮"
            iconFontSize: metadataColumn.s(11)
            accentColor: ThemeBackend.surface0 || "#313244"
            textColor: isHoveredOrHighlighted ? (ThemeBackend.text || "#cdd6f4") : (ThemeBackend.subtext0 || "#a6adc8")
            Layout.alignment: Qt.AlignVCenter
            onClicked: if (metadataColumn.hostRoot && metadataColumn.hostRoot.targetPlayer && metadataColumn.hostRoot.targetPlayer.canGoPrevious) metadataColumn.hostRoot.targetPlayer.previous()
        }

        IconButton {
            id: playPauseBtn
            objectName: "music-play-pause"
            Layout.preferredWidth: metadataColumn.s(43)
            Layout.preferredHeight: metadataColumn.s(43)
            cornerRadius: ThemeBackend.borderRadius
            buttonIcon: (metadataColumn.hostRoot && metadataColumn.hostRoot.targetPlayer && metadataColumn.hostRoot.targetPlayer.isPlaying) ? "󰏤" : "󰐊"
            iconFontSize: metadataColumn.s(15)
            accentColor: ThemeBackend.surface0 || "#313244"
            textColor: isHoveredOrHighlighted ? (ThemeBackend.mauve || "#cba6f7") : (ThemeBackend.text || "#cdd6f4")
            Layout.alignment: Qt.AlignVCenter
            onClicked: if (metadataColumn.hostRoot) MprisController.togglePlaying(metadataColumn.hostRoot.targetPlayer)
        }

        IconButton {
            id: nextMediaBtn
            objectName: "music-next"
            Layout.preferredWidth: metadataColumn.s(32)
            Layout.preferredHeight: metadataColumn.s(32)
            cornerRadius: ThemeBackend.borderRadius
            buttonIcon: "󰒭"
            iconFontSize: metadataColumn.s(11)
            accentColor: ThemeBackend.surface0 || "#313244"
            textColor: isHoveredOrHighlighted ? (ThemeBackend.text || "#cdd6f4") : (ThemeBackend.subtext0 || "#a6adc8")
            Layout.alignment: Qt.AlignVCenter
            onClicked: if (metadataColumn.hostRoot && metadataColumn.hostRoot.targetPlayer && metadataColumn.hostRoot.targetPlayer.canGoNext) metadataColumn.hostRoot.targetPlayer.next()
        }
    }
}
