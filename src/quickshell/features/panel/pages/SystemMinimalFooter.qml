import QtQuick
import QtQuick.Layouts
import "../../../"

// Elevated Disk / Network / Battery Stack (Layout B right-bottom column):
// - Disk: 12 LED blocks with soft luminous bloom behind active blocks
// - Network: glowing comet-trail packets streaming smoothly down and up
// - Battery: luminous gradient fill bar with glass sheen & flowing charge pulse
ColumnLayout {
    id: footer
    required property var sys
    spacing: 8

    readonly property color diskTint: sys.diskVal > 0.9 ? sys.cRed : sys.cAccent
    readonly property color batTint: (sys.f && sys.f.bat && sys.f.bat.ready && !sys.f.plugged && sys.batPct < 20) ? sys.cRed : sys.cAccent

    // ── 1. DISK ──
    Rectangle {
        Layout.fillWidth: true; Layout.fillHeight: true; radius: 16
        color: sys.cCard; border.width: 1; border.color: sys.cOutline; clip: true

        // Top glass specular rim
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: 14; anchors.rightMargin: 14; height: 1
            color: sys.isLight ? Qt.rgba(1, 1, 1, 0.65) : Qt.rgba(1, 1, 1, 0.09)
        }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 10; spacing: 6
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: false; spacing: 5
                Text { text: "󰋊"; font.family: ThemeBackend.iconFont; font.pixelSize: 12; color: footer.diskTint }
                Text { text: sys.f ? (sys.f.diskMount === "/" ? "Disk" : sys.f.diskMount) : "Disk"; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.DemiBold; color: ThemeBackend.text }
                Item { Layout.fillWidth: true }
                Text { text: sys.f ? sys.f.diskSub : "—"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: footer.diskTint }
            }
            Item {
                Layout.fillWidth: true; Layout.preferredHeight: 11; Layout.maximumHeight: 11
                // Soft glow under lit LED zone
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(8, parent.width * sys.diskVal)
                    height: 11; radius: 5.5
                    color: Qt.alpha(footer.diskTint, sys.isLight ? 0.16 : 0.22)
                }
                RowLayout {
                    anchors.fill: parent; anchors.topMargin: 1; anchors.bottomMargin: 1; spacing: 3
                    Repeater {
                        model: 12
                        Rectangle {
                            required property int index
                            readonly property bool lit: index < Math.round(sys.diskVal * 12)
                            Layout.fillWidth: true; Layout.fillHeight: true; radius: 2.5
                            color: lit ? footer.diskTint : Qt.alpha(sys.cSurf1, 0.85)
                            opacity: lit ? 0.95 : 0.72
                        }
                    }
                }
            }
        }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onClicked: if (sys.f && sys.f.diskCount > 1) { Sounds.playSfx("reusables/clickbutton/click.wav", 0.6); sys.f.cycleDisk(); }
        }
    }

    // ── 2. NETWORK (Glowing Comet-Trail Packets) ──
    Rectangle {
        Layout.fillWidth: true; Layout.fillHeight: true; radius: 16
        color: sys.cCard; border.width: 1; border.color: sys.cOutline; clip: true

        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: 14; anchors.rightMargin: 14; height: 1
            color: sys.isLight ? Qt.rgba(1, 1, 1, 0.65) : Qt.rgba(1, 1, 1, 0.09)
        }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 10; spacing: 4
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: false; spacing: 4
                Text { text: "󰇚"; font.family: ThemeBackend.iconFont; font.pixelSize: 11; color: sys.cAccent }
                Text { text: sys.f ? sys.f.netDownText : "0 B/s"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: sys.cAccent; elide: Text.ElideRight }
                Item { Layout.fillWidth: true }
                Text { text: "󰕒"; font.family: ThemeBackend.iconFont; font.pixelSize: 11; color: sys.cAccent2 }
                Text { text: sys.f ? sys.f.netUpText : "0 B/s"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.DemiBold; color: sys.cAccent2; elide: Text.ElideRight }
            }
            Item {
                id: netLines
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                readonly property real y1: height * 0.28
                readonly property real y2: height * 0.76
                Rectangle { x: 2; y: netLines.y1 - 0.7; width: parent.width - 4; height: 1.4; color: Qt.alpha(sys.cOutline, 0.50) }
                Rectangle { x: 2; y: netLines.y2 - 0.7; width: parent.width - 4; height: 1.4; color: Qt.alpha(sys.cOutline, 0.50) }

                // Download comets flowing left -> right
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        readonly property real ph: (sys.netPhaseDown + index * 0.333) % 1.0
                        x: ph * (netLines.width + 30) - 28
                        y: netLines.y1 - 2.2
                        width: 26; height: 4.4; radius: 2.2
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.alpha(sys.cAccent, 0.0) }
                            GradientStop { position: 0.7; color: Qt.alpha(sys.cAccent, 0.75) }
                            GradientStop { position: 1.0; color: Qt.lighter(sys.cAccent, 1.3) }
                        }
                    }
                }
                // Upload comets flowing right -> left
                Repeater {
                    model: 2
                    Rectangle {
                        required property int index
                        readonly property real ph: (sys.netPhaseUp + index * 0.5) % 1.0
                        x: (1.0 - ph) * (netLines.width + 26) - 24
                        y: netLines.y2 - 2.0
                        width: 22; height: 4.0; radius: 2.0
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.lighter(sys.cAccent2, 1.25) }
                            GradientStop { position: 0.3; color: Qt.alpha(sys.cAccent2, 0.72) }
                            GradientStop { position: 1.0; color: Qt.alpha(sys.cAccent2, 0.0) }
                        }
                    }
                }
            }
        }
    }

    // ── 3. BATTERY ──
    Rectangle {
        Layout.fillWidth: true; Layout.fillHeight: true; radius: 16
        color: sys.cCard; border.width: 1; border.color: sys.cOutline; clip: true

        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: 14; anchors.rightMargin: 14; height: 1
            color: sys.isLight ? Qt.rgba(1, 1, 1, 0.65) : Qt.rgba(1, 1, 1, 0.09)
        }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 10; spacing: 6
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: false; spacing: 4
                Text { text: (sys.f && sys.f.charging) ? "󱐋" : "󰁹"; font.family: ThemeBackend.iconFont; font.pixelSize: 12; color: footer.batTint }
                Text { text: sys.batPct + "%"; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: ThemeBackend.text }
                Item { Layout.fillWidth: true }
                Text {
                    text: sys.f ? (sys.f.batTime && sys.f.batTime !== "—" && sys.f.batTime !== "Calculating…" ? sys.f.batTime : ((sys.f.powerWatts && sys.f.powerWatts !== "—") ? (sys.f.powerWatts + "W") : "")) : ""
                    font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: ThemeBackend.subtext0; elide: Text.ElideRight
                }
            }
            Item {
                Layout.fillWidth: true; Layout.preferredHeight: 11; Layout.maximumHeight: 11
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width; height: 9; radius: 4.5
                    color: sys.cSurf1
                }
                // Soft glow around filled bar
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(10, parent.width * (sys.batPct / 100.0))
                    height: 11; radius: 5.5
                    color: Qt.alpha(footer.batTint, sys.isLight ? 0.18 : 0.28)
                }
                Rectangle {
                    id: batFill
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(8, parent.width * (sys.batPct / 100.0)); height: 9
                    radius: 4.5
                    clip: true
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.alpha(footer.batTint, 0.85) }
                        GradientStop { position: 1.0; color: Qt.lighter(footer.batTint, 1.15) }
                    }
                    Rectangle {
                        visible: !!(sys.f && sys.f.charging)
                        width: 40; height: parent.height
                        x: ((sys.vfxT * 0.50) % 1.0) * (batFill.width + 40) - 40
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.0) }
                            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.42) }
                            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                        }
                    }
                }
            }
        }
    }
}
