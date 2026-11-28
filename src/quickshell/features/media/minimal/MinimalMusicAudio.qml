import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../ui/expressive"

// Minimal Music's Audio page: master volume (ExSlider) + mute, the PipeWire output list (Audio.setDefaultOutput)
// and the MPRIS players to control (MusicPopup.selectPlayerByIndex).
Item {
    id: audioDeck
    property var st: null

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        // 1. Master Volume Strip using real ExSlider
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 46
            radius: 14
            color: audioDeck.st ? audioDeck.st.cSurface1 : ThemeBackend.surface1
            border.width: 1
            border.color: audioDeck.st ? audioDeck.st.cBorder : ThemeBackend.surface2

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 14
                spacing: 8

                Rectangle {
                    width: 30; height: 30; radius: 15
                    color: muteMa.containsMouse
                        ? (audioDeck.st ? audioDeck.st.cAccentSoft : ThemeBackend.surface2)
                        : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: audioDeck.st ? audioDeck.st.deviceIcon : "󰓃"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: 15
                        color: (audioDeck.st && audioDeck.st.muted)
                            ? (audioDeck.st.cMuted)
                            : (audioDeck.st ? audioDeck.st.cAccent : ThemeBackend.mauve)
                    }
                    MouseArea {
                        id: muteMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (audioDeck.st) audioDeck.st.toggleMute()
                    }
                }

                ExSlider {
                    id: volSlider
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    wavy: !(audioDeck.st && audioDeck.st.muted)
                    value: audioDeck.st ? (audioDeck.st.muted ? 0 : Math.min(1.0, audioDeck.st.volumePct / 100.0)) : 0.5
                    onMoved: (v) => { if (audioDeck.st) audioDeck.st.setMasterVolume(Math.round(v * 100)); }
                }

                Text {
                    Layout.preferredWidth: 38
                    horizontalAlignment: Text.AlignRight
                    text: audioDeck.st ? (audioDeck.st.muted ? "Mute" : Math.round(audioDeck.st.volumePct) + "%") : "50%"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: audioDeck.st ? audioDeck.st.cText : ThemeBackend.text
                }
            }
        }

        // 2. Output Devices + Active Players Split Row
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            // Left: Real PipeWire Output Sinks
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 3
                spacing: 6

                Text {
                    text: "Output devices"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: audioDeck.st ? audioDeck.st.cMuted : ThemeBackend.subtext1
                }

                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: outCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: outCol
                        width: parent.width
                        spacing: 6

                        Repeater {
                            model: Audio.outputs || []
                            Rectangle {
                                required property var modelData
                                readonly property bool isDefault: Boolean(Audio.defaultSink && modelData && Audio.defaultSink.id === modelData.id)
                                readonly property string label: Audio.getNodeName(modelData)

                                width: outCol.width
                                height: 36
                                radius: 11
                                color: isDefault
                                    ? (audioDeck.st ? audioDeck.st.cAccentSoft : ThemeBackend.surface2)
                                    : (devMa.containsMouse ? (audioDeck.st ? audioDeck.st.cSurface1 : ThemeBackend.surface1) : Qt.rgba(0, 0, 0, 0))
                                border.width: 1
                                border.color: isDefault
                                    ? (audioDeck.st ? Qt.rgba(audioDeck.st.cAccent.r, audioDeck.st.cAccent.g, audioDeck.st.cAccent.b, 0.45) : ThemeBackend.mauve)
                                    : (audioDeck.st ? audioDeck.st.cBorder : ThemeBackend.surface2)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    Text {
                                        text: label.toLowerCase().indexOf("head") >= 0 ? "󰋋" : (label.toLowerCase().indexOf("hdmi") >= 0 ? "󰡁" : "󰓃")
                                        font.family: ThemeBackend.iconFont
                                        font.pixelSize: 14
                                        color: isDefault ? (audioDeck.st ? audioDeck.st.cAccent : ThemeBackend.mauve) : (audioDeck.st ? audioDeck.st.cSubtext : ThemeBackend.subtext0)
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: label
                                        font.family: ThemeBackend.fontFamily
                                        font.pixelSize: 12
                                        font.weight: isDefault ? Font.DemiBold : Font.Normal
                                        color: audioDeck.st ? audioDeck.st.cText : ThemeBackend.text
                                    }
                                    Text {
                                        visible: isDefault
                                        text: "󰄬"
                                        font.family: ThemeBackend.iconFont
                                        font.pixelSize: 13
                                        color: audioDeck.st ? audioDeck.st.cAccent : ThemeBackend.mauve
                                    }
                                }
                                MouseArea {
                                    id: devMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Audio.setDefaultOutput(modelData);
                                        Sounds.playSfx("reusables/clickbutton/click.wav");
                                    }
                                }
                            }
                        }

                        Text {
                            visible: !Audio.outputs || Audio.outputs.length === 0
                            text: "No PipeWire outputs available"
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: 11
                            color: audioDeck.st ? audioDeck.st.cMuted : ThemeBackend.subtext1
                        }
                    }
                }
            }

            // Right: Active Media Sources (Real MPRIS Players)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 2
                spacing: 6

                Text {
                    text: "Sources"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: audioDeck.st ? audioDeck.st.cMuted : ThemeBackend.subtext1
                }

                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: srcCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: srcCol
                        width: parent.width
                        spacing: 6

                        Repeater {
                            model: audioDeck.st ? audioDeck.st.realPlayers : []
                            Rectangle {
                                required property var modelData
                                required property int index
                                readonly property bool isCur: Boolean(audioDeck.st && audioDeck.st.host && audioDeck.st.hasTrack && audioDeck.st.host.currentPlayerIndex === index)

                                width: srcCol.width
                                height: 36
                                radius: 11
                                color: isCur
                                    ? (audioDeck.st ? audioDeck.st.cAccentSoft : ThemeBackend.surface2)
                                    : (pMa.containsMouse ? (audioDeck.st ? audioDeck.st.cSurface1 : ThemeBackend.surface1) : Qt.rgba(0, 0, 0, 0))
                                border.width: 1
                                border.color: isCur
                                    ? (audioDeck.st ? Qt.rgba(audioDeck.st.cAccent.r, audioDeck.st.cAccent.g, audioDeck.st.cAccent.b, 0.45) : ThemeBackend.mauve)
                                    : (audioDeck.st ? audioDeck.st.cBorder : ThemeBackend.surface2)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 7
                                    Text {
                                        text: modelData && modelData.isPlaying ? "󰐊" : "󰎈"
                                        font.family: ThemeBackend.iconFont
                                        font.pixelSize: 13
                                        color: isCur ? (audioDeck.st ? audioDeck.st.cAccent : ThemeBackend.mauve) : (audioDeck.st ? audioDeck.st.cSubtext : ThemeBackend.subtext0)
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: modelData ? (modelData.identity || modelData.desktopEntry || "Player") : "Player"
                                        font.family: ThemeBackend.fontFamily
                                        font.pixelSize: 12
                                        font.weight: isCur ? Font.DemiBold : Font.Normal
                                        color: audioDeck.st ? audioDeck.st.cText : ThemeBackend.text
                                    }
                                }
                                MouseArea {
                                    id: pMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (audioDeck.st) audioDeck.st.selectRealPlayer(index)
                                }
                            }
                        }

                        // Quiet note when no MPRIS player is open
                        Rectangle {
                            visible: !audioDeck.st || audioDeck.st.realPlayers.length === 0
                            width: srcCol.width
                            height: 48
                            radius: 11
                            color: Qt.rgba(0, 0, 0, 0)
                            border.width: 1
                            border.color: audioDeck.st ? audioDeck.st.cBorder : ThemeBackend.surface2
                            Text {
                                anchors.fill: parent
                                anchors.margins: 8
                                verticalAlignment: Text.AlignVCenter
                                wrapMode: Text.WordWrap
                                text: "Open Spotify or a browser to control live playback"
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: 10
                                color: audioDeck.st ? audioDeck.st.cMuted : ThemeBackend.subtext1
                            }
                        }
                    }
                }
            }
        }
    }
}
