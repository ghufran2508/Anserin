import QtQuick
import "../../"
import "."

// A month and what is on the picked day (CalendarEvents keeps it). An event with a time is written with it: "15:00 Dentist".
Item {
    id: cal
    property date now: new Date()
    property int year: now.getFullYear()
    property int month: now.getMonth()
    property int day: now.getDate()
    readonly property bool typing: ask.activeFocus
    readonly property int days: new Date(year, month + 1, 0).getDate()
    readonly property int first: new Date(year, month, 1).getDay()
    readonly property var events: CalendarEvents.eventsOn(year, month, day)
    width: 428; height: 206
    Component.onCompleted: CalendarEvents.use()
    function step(d) {
        const m = new Date(year, month + d, 1);
        year = m.getFullYear(); month = m.getMonth();
        day = year === now.getFullYear() && month === now.getMonth() ? now.getDate() : Math.min(day, days);
        Sounds.playSfx("reusables/draggable/tick.wav", 0.5);
    }
    function add() {
        const t = ask.text.match(/(^|\s)(([01]?\d|2[0-3]):[0-5]\d)(\s|$)/), name = t ? ask.text.replace(t[0], " ").trim() : ask.text;
        if (!CalendarEvents.add(year, month, day, name, t ? t[2] : "")) return;
        ask.text = ""; ask.focus = false;
        Sounds.playSfx("reusables/clickbutton/click.wav");
        Night.burst(ask, 10, 18, 7, 90, 6);
    }
    onDayChanged: ask.text = ""

    Grid {
        id: calGrid
        columns: 7
        Repeater {
            model: ["S", "M", "T", "W", "T", "F", "S"]
            NightText { required property string modelData; width: 34; height: 29; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; font.pixelSize: 13; color: Night.dim }
        }
        Repeater {
            model: 42
            Item {
                id: cell
                required property int index
                readonly property int n: index - cal.first + 1
                readonly property bool real: n >= 1 && n <= cal.days
                readonly property bool today: real && n === cal.now.getDate() && cal.month === cal.now.getMonth() && cal.year === cal.now.getFullYear()
                readonly property bool on: real && n === cal.day
                width: 34; height: 29
                Rectangle { anchors.fill: parent; radius: 14.5; visible: cell.on || area.containsMouse; color: cell.on ? Night.text : Qt.rgba(1, 1, 1, 0.07) }
                NightText {
                    anchors.centerIn: parent
                    text: cell.real ? cell.n : ""
                    font.pixelSize: 13; font.features: ({ "tnum": 1 })
                    weight: cell.on || cell.today ? Font.DemiBold : Font.Normal
                    color: cell.on ? Night.ink : cell.today ? Night.accent : Night.sub
                }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 23; width: 4; height: 4; radius: 2; color: cell.on ? Night.ink : Night.accent; visible: cell.real && CalendarEvents.hasEvents(cal.year, cal.month, cell.n) }
                MouseArea { id: area; anchors.fill: parent; enabled: cell.real; hoverEnabled: enabled; cursorShape: Qt.PointingHandCursor; onClicked: { cal.day = cell.n; Sounds.playSfx("reusables/draggable/tick.wav", 0.5); } }
            }
        }
    }
    NightWheel { anchors.fill: calGrid; onStepped: (d) => cal.step(d) }
    Column {
        x: 266; width: 162
        NightText { width: parent.width; height: 31; verticalAlignment: Text.AlignVCenter; text: Qt.formatDate(new Date(cal.year, cal.month, cal.day), "dddd, d"); weight: Font.Medium }
        ListView {
            width: parent.width; height: Math.min(contentHeight, 136)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: cal.events
            delegate: Item {
                id: ev
                required property var modelData
                readonly property bool own: modelData.kind === "own"
                width: ListView.view.width; height: 46
                HoverHandler { id: over }
                NightText { y: 4; width: parent.width - (remove.visible ? 30 : 0); text: ev.modelData.title }
                NightText { y: 24; width: parent.width; font.pixelSize: 13; color: Night.sub; text: ev.own ? ev.modelData.time || "All day" : ev.modelData.note || "Holiday" }
                NightButton { id: remove; visible: ev.own && over.hovered; anchors.right: parent.right; y: 4; width: 28; height: 28; icon: "\u{F0156}"; onClicked: CalendarEvents.remove(ev.modelData.id) }
            }
        }
        Item {
            width: parent.width; height: 36
            TextInput {
                id: ask
                anchors.fill: parent
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                maximumLength: 80
                font.family: Night.font; font.pixelSize: 14
                color: Night.text
                selectionColor: Qt.alpha(Night.accent, 0.4)
                onAccepted: cal.add()
                Keys.onEscapePressed: { text = ""; focus = false; }
                NightText { anchors.verticalCenter: parent.verticalCenter; visible: ask.text === ""; text: "Add an event"; font.pixelSize: 14; color: Night.dim }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: ask.activeFocus ? Night.accent : Night.hair }
        }
    }
}
