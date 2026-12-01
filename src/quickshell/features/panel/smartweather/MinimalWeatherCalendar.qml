import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../ui/expressive"

// Minimal Weather's month calendar (the left card under the sky). Today is a filled cookie; the picked day a filled
// circle that turns into a cookie under the pointer; a day with a holiday or an own event has a small dot. The month
// slides in from the side it was asked from.
Rectangle {
    id: cal
    required property var page

    radius: 20
    color: page.cCard
    border.width: 1
    border.color: page.cOutline

    // days from today, for a day of the shown month (-1 when it is not one of the forecast's days)
    function forecastIndex(dayNum) {
        const today = new Date(page.nowDate.getFullYear(), page.nowDate.getMonth(), page.nowDate.getDate());
        const d = new Date(page.viewYear, page.viewMonth, dayNum);
        const diff = Math.round((d - today) / 86400000);
        return diff >= 0 && diff < page.forecastList.length ? diff : -1;
    }
    function stepMonth(dir) {
        Sounds.playSfx("reusables/draggable/tick.wav", 0.5);
        let m = page.viewMonth + dir, y = page.viewYear;
        if (m < 0) { m = 11; y--; } else if (m > 11) { m = 0; y++; }
        page.viewYear = y;
        page.viewMonth = m;
        page.selectedCalDay = Math.min(page.selectedCalDay, new Date(y, m + 1, 0).getDate());
        slide.startFrom(dir);      // from the side it came from, springing home to 0
    }
    function pick(dayNum) {
        Sounds.playSfx("reusables/draggable/tick.wav", 0.5);
        page.selectedCalDay = dayNum;
        const i = forecastIndex(dayNum);
        if (i !== -1) { page.selectedDayIdx = i; page.selectedHourIdx = page.nowSlot; }
    }

    // -1 / +1 right after a month change, springing back to 0
    ExSpring { id: slide; token: "spatialDefault"; target: 0 }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Text {
                text: page.monthNames[page.viewMonth] + " " + page.viewYear
                font.family: ThemeBackend.fontFamily; font.pixelSize: 13; font.weight: Font.Bold; color: ThemeBackend.text
            }
            ExButton {
                visible: page.selectedCalDay !== page.nowDate.getDate() || page.viewMonth !== page.nowDate.getMonth() || page.viewYear !== page.nowDate.getFullYear()
                variant: "tonal"; size: "xs"; text: "Today"
                implicitHeight: 24
                onClicked: {
                    page.viewYear = page.nowDate.getFullYear();
                    page.viewMonth = page.nowDate.getMonth();
                    cal.pick(page.nowDate.getDate());
                }
            }
            Item { Layout.fillWidth: true }
            ExButton { variant: "text"; size: "xs"; icon: "󰅁"; implicitWidth: 28; implicitHeight: 28; clickSound: ""; onClicked: cal.stepMonth(-1) }
            ExButton { variant: "text"; size: "xs"; icon: "󰅂"; implicitWidth: 28; implicitHeight: 28; clickSound: ""; onClicked: cal.stepMonth(1) }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 2
            Repeater {
                model: ["S", "M", "T", "W", "T", "F", "S"]
                Text {
                    required property string modelData
                    required property int index
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold
                    color: (index === 0 || index === 6) ? page.cAccent2 : ThemeBackend.subtext1
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 7; rowSpacing: 1; columnSpacing: 3
            opacity: 1 - Math.min(1, Math.abs(slide.value)) * 0.9
            transform: Translate { x: slide.value * 26 }

            Repeater {
                model: 42
                Item {
                    id: cell
                    required property int index
                    readonly property int dayNum: index - page.firstWeekday + 1
                    readonly property bool valid: dayNum >= 1 && dayNum <= page.daysInMonth
                    readonly property bool isSel: valid && dayNum === page.selectedCalDay
                    readonly property bool isToday: valid && dayNum === page.nowDate.getDate()
                                                    && page.viewMonth === page.nowDate.getMonth() && page.viewYear === page.nowDate.getFullYear()
                    readonly property bool filled: isSel || isToday
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ExSpring { id: press; token: "spatialFast"; eps: 0.0005; target: cm.pressed ? 0.88 : 1 }

                    ExShape {
                        id: mark
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height) + 2; height: width
                        scale: press.value
                        visible: cell.valid && (cell.filled || cm.containsMouse)
                        shape: cell.isToday || (cell.isSel && cm.containsMouse) ? "cookie" : "circle"
                        lobes: 9
                        spin: cell.isToday ? 12 : 0
                        color: cell.isSel ? page.cAccent
                             : cell.isToday ? Qt.alpha(page.cAccent, 0.28)
                             : Qt.alpha(ThemeBackend.text, 0.08)
                        Behavior on color { ColorAnimation { duration: ExMotion.fast } }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        visible: cell.valid
                        text: String(cell.dayNum)
                        scale: press.value
                        font.family: ThemeBackend.fontFamily; font.pixelSize: 11
                        font.weight: cell.filled ? Font.Bold : Font.Normal
                        color: cell.isSel ? page.onAccent : (cell.isToday ? page.cAccent : ThemeBackend.text)
                    }
                    // something happens this day (a holiday or an own event): a small dot at the top right
                    Rectangle {
                        visible: cell.valid && CalendarEvents.hasEvents(page.viewYear, page.viewMonth, cell.dayNum)
                        x: parent.width / 2 + 7; y: parent.height / 2 - 11
                        width: 4; height: 4; radius: 2
                        color: cell.isSel ? page.onAccent : page.cAccent
                    }
                    MouseArea {
                        id: cm
                        anchors.fill: parent
                        enabled: cell.valid
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: cal.pick(cell.dayNum)
                    }
                }
            }
        }
    }
}
