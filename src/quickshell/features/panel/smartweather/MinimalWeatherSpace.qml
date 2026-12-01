import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../ui/expressive"
import "."

// Minimal Weather's cards in space: five hours from now (a click picks one, and the Earth above shows that moment)
// and the next five days (a click picks the day). They slide in from the right on the flight up (page.ascentT).
ColumnLayout {
    id: space
    required property var page
    spacing: 9

    // Hourly Pills
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 46
        Layout.maximumHeight: 46
        spacing: 6

        Repeater {
            model: space.page.hourlyList.length
            Rectangle {
                required property int index
                readonly property var hItem: space.page.hourlyList[index]
                readonly property bool sel: space.page.selectedHourIdx === index
                Layout.fillWidth: true; Layout.fillHeight: true
                radius: sel ? 12 : 14
                Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                color: sel
                    ? Qt.rgba(space.page.cAccent.r, space.page.cAccent.g, space.page.cAccent.b, space.page.isLight ? 0.22 : 0.24)
                    : (hMa.containsMouse ? Qt.alpha(space.page.cSurf1, 0.85) : space.page.cCard)
                border.width: 1
                border.color: sel ? Qt.alpha(space.page.cAccent, 0.72) : space.page.cOutline

                Rectangle {
                    visible: sel
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.leftMargin: 10; anchors.rightMargin: 10; height: 1.5; radius: 1
                    color: Qt.alpha(space.page.cAccent, 0.90)
                }

                Row {
                    anchors.centerIn: parent; spacing: 5
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: hItem ? (hItem.icon || "󰖙") : ""
                        font.family: ThemeBackend.iconFont; font.pixelSize: 15
                        color: sel ? space.page.cAccent : ThemeBackend.text
                    }
                    Column {
                        Text {
                            text: (hItem ? hItem.time : "")
                                + " " + (hItem && !isNaN(hItem.temp) ? Math.round(hItem.temp) + "°" : "--")
                            font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: ThemeBackend.text
                        }
                        Text {
                            text: hItem ? (hItem.cond || "") : ""
                            font.family: ThemeBackend.fontFamily; font.pixelSize: 8; color: sel ? space.page.cAccent : ThemeBackend.subtext1
                        }
                    }
                }
                MouseArea {
                    id: hMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { Sounds.playSfx("reusables/draggable/tick.wav", 0.55); space.page.selectedHourIdx = index; }
                }
            }
        }
    }

    // Next 5 Days Card with glowing range bars
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 20
        color: space.page.cCard
        border.width: 1
        border.color: space.page.cOutline

        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: 18; anchors.rightMargin: 18; height: 1
            color: space.page.isLight ? Qt.rgba(1, 1, 1, 0.65) : Qt.rgba(1, 1, 1, 0.10)
        }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 11; spacing: 5

            RowLayout {
                Layout.fillWidth: true
                Text { text: "Next 5 days"; font.family: ThemeBackend.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: ThemeBackend.text }
                Item { Layout.fillWidth: true }
                Text {
                    text: "󰖜 " + (space.page.dayObj ? space.page.dayObj.sunrise : "--:--") + "    󰖛 " + (space.page.dayObj ? space.page.dayObj.sunset : "--:--")
                    font.family: ThemeBackend.fontFamily; font.pixelSize: 10; color: ThemeBackend.subtext0
                }
            }

            Repeater {
                model: space.page.forecastList.length
                Rectangle {
                    required property int index
                    readonly property var fItem: space.page.forecastList[index]
                    readonly property bool sel: space.page.selectedDayIdx === index
                    readonly property real span: Math.max(1, space.page.maxWeekTemp - space.page.minWeekTemp)
                    readonly property real f0: fItem ? Math.max(0, (fItem.min - space.page.minWeekTemp) / span) : 0.2
                    readonly property real f1: fItem ? Math.min(1, (fItem.max - space.page.minWeekTemp) / span) : 0.8

                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 10
                    color: sel ? Qt.alpha(space.page.cAccent, 0.18) : (dMa.containsMouse ? Qt.alpha(space.page.cSurf1, 0.72) : Qt.alpha(space.page.cSurf1, 0.42))
                    border.width: sel ? 1 : 0; border.color: Qt.alpha(space.page.cAccent, 0.42)

                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 10
                        Text { Layout.preferredWidth: 44; text: fItem ? fItem.day : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: sel ? space.page.cAccent : ThemeBackend.text }
                        Text { Layout.preferredWidth: 18; text: fItem ? (fItem.icon || "󰖙") : ""; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: space.page.cAccent }
                        Text { Layout.preferredWidth: 82; text: fItem ? fItem.desc : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; color: ThemeBackend.subtext0; elide: Text.ElideRight }
                        Rectangle {
                            Layout.preferredHeight: 17; Layout.preferredWidth: 34; radius: 8.5; color: Qt.alpha(space.page.cAccent, 0.16)
                            Text { anchors.centerIn: parent; text: (fItem ? Math.round(fItem.pop || 0) : 0) + "%"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: space.page.cAccent }
                        }
                        Text { Layout.preferredWidth: 24; text: (fItem ? Math.round(fItem.min) : 0) + "°"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; color: ThemeBackend.subtext1; horizontalAlignment: Text.AlignRight }
                        Item {
                            Layout.fillWidth: true; Layout.preferredHeight: 9
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 5; radius: 2.5; color: Qt.alpha(space.page.cSurf1, 0.9) }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: parent.width * f0 - 2; width: Math.max(14, parent.width * (f1 - f0) + 4); height: 9; radius: 4.5
                                color: Qt.alpha(space.page.cAccent, sel ? 0.34 : 0.18)
                            }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: parent.width * f0; width: Math.max(10, parent.width * (f1 - f0)); height: 5; radius: 2.5
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: space.page.cAccent2 }
                                    GradientStop { position: 1.0; color: space.page.cAccent }
                                }
                            }
                        }
                        Text { Layout.preferredWidth: 26; text: (fItem ? Math.round(fItem.max) : 0) + "°"; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: ThemeBackend.text }
                    }

                    MouseArea {
                        id: dMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Sounds.playSfx("reusables/draggable/tick.wav", 0.55);
                            space.page.selectedDayIdx = index;
                            space.page.selectedHourIdx = index === 0 ? space.page.nowSlot : Math.min(4, space.page.hourlyList.length - 1);
                        }
                    }
                }
            }
        }
    }
}
