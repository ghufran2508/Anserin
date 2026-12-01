import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../ui/expressive"

// Minimal Weather's day card (Overview page, right): what happens on the day picked in the calendar. Public holidays
// of the Location's country and the user's own events (CalendarEvents). The + opens a small line to add an event
// (a name, and a time if wanted); an own event shows a remove button under the pointer. When the day is one of the
// forecast's, a quiet line under the date says its weather.
Rectangle {
    id: card
    required property var page

    readonly property int y0: page.viewYear
    readonly property int m0: page.viewMonth
    readonly property int d0: page.selectedCalDay
    readonly property var events: CalendarEvents.eventsOn(y0, m0, d0)
    readonly property bool typing: nameIn.activeFocus || timeIn.activeFocus
    property bool composing: false

    // the forecast for this day, when it covers it
    readonly property var fItem: {
        const today = new Date(page.nowDate.getFullYear(), page.nowDate.getMonth(), page.nowDate.getDate());
        const i = Math.round((new Date(y0, m0, d0) - today) / 86400000);
        return i >= 0 && i < page.forecastList.length ? page.forecastList[i] : null;
    }

    function openComposer(on) {
        composing = on;
        if (on) nameIn.forceActiveFocus();
        else { nameIn.text = ""; timeIn.text = ""; nameIn.focus = false; timeIn.focus = false; }
    }
    function submit() {
        if (!CalendarEvents.add(y0, m0, d0, nameIn.text, timeIn.text)) return;
        Sounds.playSfx("reusables/clickbutton/click.wav");
        openComposer(false);
    }
    // a different day closes a half-typed event
    onD0Changed: if (composing) openComposer(false)
    onM0Changed: if (composing) openComposer(false)

    Component.onCompleted: CalendarEvents.use()

    radius: 20
    color: page.cCard
    border.width: 1
    border.color: page.cOutline

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1      // takes the room left of the + whether or not the weather line shows
                spacing: 1
                Text {
                    Layout.fillWidth: true
                    text: page.dayNames[new Date(card.y0, card.m0, card.d0).getDay()] + " " + card.d0 + " " + page.monthNames[card.m0].slice(0, 3)
                    font.family: ThemeBackend.fontFamily; font.pixelSize: 13; font.weight: Font.Bold; color: ThemeBackend.text
                }
                Text {
                    visible: !!card.fItem
                    text: card.fItem ? (card.fItem.desc + ", " + Math.round(card.fItem.min) + "° to " + Math.round(card.fItem.max) + "°") : ""
                    font.family: ThemeBackend.fontFamily; font.pixelSize: 10; color: ThemeBackend.subtext0
                    elide: Text.ElideRight; Layout.fillWidth: true
                }
            }
            ExButton {
                variant: card.composing ? "filled" : "tonal"
                size: "xs"
                icon: card.composing ? "󰅖" : "󰐕"
                implicitWidth: 30; implicitHeight: 30
                onClicked: card.openComposer(!card.composing)
            }
        }

        // the line to add an event: opens on a spring under the date
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: composeH.value
            ExSpring { id: composeH; token: "spatialDefault"; target: card.composing ? 34 : 0 }
            visible: composeH.value > 1
            clip: true
            radius: 12
            color: ThemeBackend.surface1
            opacity: Math.min(1, composeH.value / 34)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10; anchors.rightMargin: 4
                spacing: 6
                TextInput {
                    id: nameIn
                    Layout.fillWidth: true
                    verticalAlignment: Text.AlignVCenter
                    clip: true
                    font.family: ThemeBackend.fontFamily; font.pixelSize: 11
                    color: ThemeBackend.text
                    selectionColor: Qt.alpha(page.cAccent, 0.4)
                    maximumLength: 80
                    Keys.onEscapePressed: card.openComposer(false)
                    Keys.onTabPressed: timeIn.forceActiveFocus()
                    onAccepted: card.submit()
                    Text {
                        anchors.fill: parent; verticalAlignment: Text.AlignVCenter
                        visible: !parent.text
                        text: "Event name"
                        font: parent.font; color: ThemeBackend.subtext0
                    }
                }
                Rectangle {
                    Layout.preferredWidth: 50; Layout.preferredHeight: 24
                    radius: 8
                    color: Qt.alpha(ThemeBackend.text, timeIn.activeFocus ? 0.10 : 0.05)
                    TextInput {
                        id: timeIn
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        font.family: ThemeBackend.fontFamily; font.pixelSize: 11
                        color: ThemeBackend.text
                        maximumLength: 5
                        validator: RegularExpressionValidator { regularExpression: /^[0-9:]{0,5}$/ }
                        Keys.onEscapePressed: card.openComposer(false)
                        onAccepted: card.submit()
                        Text {
                            anchors.fill: parent
                            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                            visible: !parent.text
                            text: "Time"
                            font: parent.font; color: ThemeBackend.subtext0
                        }
                    }
                }
                ExButton {
                    variant: "filled"; size: "xs"; text: "Add"
                    implicitHeight: 26
                    enabled: nameIn.text.trim() !== ""
                    clickSound: ""
                    onClicked: card.submit()
                }
            }
        }

        // the day's events
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: card.events.length > 0
            clip: true
            spacing: 6
            boundsBehavior: Flickable.StopAtBounds
            model: card.events
            delegate: Rectangle {
                id: ev
                required property var modelData
                readonly property bool holiday: modelData.kind === "holiday"
                width: list.width
                height: 42
                radius: 12
                color: holiday ? Qt.alpha(page.cAccent, 0.14) : Qt.alpha(ThemeBackend.text, 0.05)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8; anchors.rightMargin: 6
                    spacing: 8
                    Rectangle {
                        Layout.preferredWidth: 3; Layout.preferredHeight: 22
                        radius: 1.5
                        color: ev.holiday ? page.cAccent : Qt.alpha(page.cAccent, 0.5)
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            text: ev.modelData.title
                            font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.DemiBold; color: ThemeBackend.text
                            elide: Text.ElideRight; Layout.fillWidth: true
                        }
                        Text {
                            text: ev.holiday ? (ev.modelData.note || "Holiday") : (ev.modelData.time !== "" ? ev.modelData.time : "All day")
                            font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: ThemeBackend.subtext0
                        }
                    }
                    ExButton {
                        visible: !ev.holiday
                        opacity: evMa.containsMouse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: ExMotion.fast } }
                        variant: "text"; size: "xs"; icon: "󰅖"
                        implicitWidth: 26; implicitHeight: 26
                        onClicked: CalendarEvents.remove(ev.modelData.id)
                    }
                }
                MouseArea { id: evMa; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
            }
        }

        // nothing on this day: a calm note that fills the card
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: card.events.length === 0
            Column {
                anchors.centerIn: parent
                spacing: 8
                ExShape {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 40; height: 40
                    shape: "cookie"; lobes: 9
                    color: Qt.alpha(page.cAccent, 0.16)
                    Text { anchors.centerIn: parent; text: "󰃭"; font.family: ThemeBackend.iconFont; font.pixelSize: 17; color: page.cAccent }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Nothing on this day"
                    font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.DemiBold; color: ThemeBackend.text
                }
            }
        }
    }
}
