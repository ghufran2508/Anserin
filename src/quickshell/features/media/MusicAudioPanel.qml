import QtQuick
import QtQuick.Layouts
import "../../"
import "../../ui"
import "../../ui/expressive"

// Music's Audio section (third tab after Equalizer | Lyrics, Classic and Split): master volume (ExSlider) with
// mute, the PipeWire outputs (Audio.setDefaultOutput) and the MPRIS players MusicPopup controls
// (selectPlayerByIndex). Classic lays the two lists side by side; Split, being narrow, stacks them.
Item {
    id: audioView
    property var hostRoot: null
    property int sectionIndex: 0

    function s(v) { return hostRoot ? hostRoot.s(v) : Scaler.s(v); }

    readonly property bool narrow: hostRoot ? hostRoot.appearance === "m3" : false
    readonly property var sink: Audio.defaultSink
    readonly property bool muted: Boolean(sink && sink.audio && sink.audio.muted)
    readonly property int volumePct: sink && sink.audio ? Math.round(sink.audio.volume * 100) : 0
    function deviceIcon(name) {
        const n = String(name || "").toLowerCase();
        if (n.indexOf("head") >= 0 || n.indexOf("buds") >= 0 || n.indexOf("airpods") >= 0) return "󰋋";
        if (n.indexOf("hdmi") >= 0 || n.indexOf("display") >= 0) return "󰡁";
        return "󰓃";
    }

    x: sectionIndex === 2 ? 0 : parent.width + s(24)
    opacity: sectionIndex === 2 ? 1.0 : 0.0
    visible: opacity > 0.0
    clip: true

    Behavior on x { NumberAnimation { duration: 420; easing.type: Easing.OutQuart } }
    Behavior on opacity { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

    // one row of a list: a device or a player
    component ChoiceRow: Rectangle {
        id: row
        property string icon: ""
        property string label: ""
        property bool current: false
        signal picked()
        width: parent ? parent.width : 0
        height: audioView.s(34)
        radius: Math.min(ThemeBackend.borderRadius, audioView.s(11))
        color: current ? Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.18)
                       : (rowMa.containsMouse ? ThemeBackend.surface1 : "transparent")
        border.width: 1
        border.color: current ? Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.45)
                              : Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.45)
        Behavior on color { ColorAnimation { duration: 160 } }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: audioView.s(10)
            anchors.rightMargin: audioView.s(10)
            spacing: audioView.s(8)
            Text {
                text: row.icon
                font.family: ThemeBackend.iconFont
                font.pixelSize: audioView.s(14)
                color: row.current ? ThemeBackend.mauve : ThemeBackend.subtext0
            }
            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: row.label
                font.family: ThemeBackend.fontFamily
                font.pixelSize: audioView.s(12)
                font.weight: row.current ? Font.DemiBold : Font.Normal
                color: ThemeBackend.text
            }
            Text {
                visible: row.current
                text: "󰄬"
                font.family: ThemeBackend.iconFont
                font.pixelSize: audioView.s(13)
                color: ThemeBackend.mauve
            }
        }
        MouseArea {
            id: rowMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: row.picked()
        }
    }

    component ListTitle: Text {
        font.family: ThemeBackend.fontFamily
        font.pixelSize: audioView.s(11)
        font.weight: Font.DemiBold
        color: ThemeBackend.subtext1
    }

    component QuietNote: Text {
        width: parent ? parent.width : 0
        wrapMode: Text.WordWrap
        font.family: ThemeBackend.fontFamily
        font.pixelSize: audioView.s(11)
        color: ThemeBackend.subtext1
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: audioView.s(10)

        // master volume
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: audioView.s(44)
            radius: Math.min(ThemeBackend.borderRadius, audioView.s(14))
            color: ThemeBackend.surface0
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: audioView.s(8)
                anchors.rightMargin: audioView.s(12)
                spacing: audioView.s(8)
                Rectangle {
                    Layout.preferredWidth: audioView.s(30)
                    Layout.preferredHeight: audioView.s(30)
                    radius: width / 2
                    color: muteMa.containsMouse ? ThemeBackend.surface1 : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: audioView.muted ? "󰖁" : audioView.deviceIcon(audioView.sink ? Audio.getNodeName(audioView.sink) : "")
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: audioView.s(15)
                        color: audioView.muted ? ThemeBackend.subtext1 : ThemeBackend.mauve
                    }
                    MouseArea {
                        id: muteMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: audioView.sink !== null
                        onClicked: {
                            Audio.toggleMute(audioView.sink);
                            Sounds.playSfx("reusables/toggle/sfx.wav");
                        }
                    }
                }
                ExSlider {
                    Layout.fillWidth: true
                    Layout.preferredHeight: audioView.s(34)
                    enabled: audioView.sink !== null
                    wavy: !audioView.muted
                    value: audioView.muted ? 0 : Math.min(1.0, audioView.volumePct / 100.0)
                    onMoved: (v) => {
                        if (!audioView.sink) return;
                        const pct = Math.max(0, Math.min(100, Math.round(v * 100)));
                        if (pct > 0 && audioView.muted) Audio.toggleMute(audioView.sink);
                        Audio.setVolume(audioView.sink, pct);
                    }
                }
                Text {
                    Layout.preferredWidth: audioView.s(38)
                    horizontalAlignment: Text.AlignRight
                    text: audioView.muted ? "Mute" : audioView.volumePct + "%"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: audioView.s(12)
                    font.bold: true
                    color: ThemeBackend.text
                }
            }
        }

        // outputs + players: side by side (Classic) or stacked (Split)
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: audioView.narrow ? 1 : 2
            columnSpacing: audioView.s(10)
            rowSpacing: audioView.s(8)

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 3
                spacing: audioView.s(6)
                ListTitle { text: "Output devices" }
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: outCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: outCol
                        width: parent.width
                        spacing: audioView.s(6)
                        Repeater {
                            model: Audio.outputs || []
                            ChoiceRow {
                                required property var modelData
                                label: Audio.getNodeName(modelData)
                                icon: audioView.deviceIcon(label)
                                current: Boolean(audioView.sink && modelData && audioView.sink.id === modelData.id)
                                onPicked: {
                                    Audio.setDefaultOutput(modelData);
                                    Sounds.playSfx("reusables/clickbutton/click.wav");
                                }
                            }
                        }
                        QuietNote {
                            visible: !Audio.outputs || Audio.outputs.length === 0
                            text: "No PipeWire outputs available"
                        }
                    }
                }
            }

            // stacked (Split): only as tall as its players, so Output devices gets the rest
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: !audioView.narrow
                Layout.preferredWidth: 2
                spacing: audioView.s(6)
                ListTitle { text: "Sources" }
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: !audioView.narrow
                    Layout.preferredHeight: audioView.narrow ? Math.min(srcCol.implicitHeight, audioView.s(116)) : -1
                    contentHeight: srcCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: srcCol
                        width: parent.width
                        spacing: audioView.s(6)
                        Repeater {
                            model: audioView.hostRoot ? audioView.hostRoot.playerList : []
                            ChoiceRow {
                                required property var modelData
                                required property int index
                                label: audioView.hostRoot && audioView.hostRoot.playerOptions[index] ? audioView.hostRoot.playerOptions[index] : "Player"
                                icon: modelData && modelData.isPlaying ? "󰐊" : "󰎈"
                                current: Boolean(audioView.hostRoot && audioView.hostRoot.hasTargetPlayer && audioView.hostRoot.currentPlayerIndex === index)
                                onPicked: {
                                    audioView.hostRoot.selectPlayerByIndex(index);
                                    Sounds.playSfx("reusables/iconbutton/click.wav");
                                }
                            }
                        }
                        QuietNote {
                            visible: !audioView.hostRoot || audioView.hostRoot.playerList.length === 0
                            text: "Open Spotify or a browser to control playback"
                        }
                    }
                }
            }
        }
    }
}
