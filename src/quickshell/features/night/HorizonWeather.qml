import QtQuick
import QtQuick.Shapes
import "NightHours.js" as Hours
import "../../"
import "../panel/smartweather"
import "."

// The Weather page in the night looks: the sky as it is now, the sun's way across it (drag it, or point at an hour, to
// see the sky of then), the hours to come, a calendar and the week.
Item {
    id: page
    property var hub
    property bool active: false
    property rect frame: Qt.rect(0, 0, 0, 0)   // the window round it, in its own coordinates; none: on the open sky
    property var corners: [0, 0, 0, 0]
    property int tab: 0
    readonly property bool typing: calendar.typing
    onTypingChanged: if (hub) hub.pageTyping = typing
    Component.onDestruction: if (hub && typing) hub.pageTyping = false
    implicitWidth: 428; implicitHeight: rows.height

    readonly property var days: Weather.forecast || []
    readonly property var today: days.length > 0 ? days[0] : null
    property date now: new Date()
    property real smoothHour: 0         // the hour with seconds, so the sun and moon glide instead of stepping
    onActiveChanged: {
        if (active) { now = new Date(); tickClock(); } else peek = -1;
    }
    Component.onCompleted: tickClock()
    // once a second for the sky; the forecast data itself is refreshed once a minute
    function tickClock() {
        const d = new Date();
        smoothHour = d.getHours() + d.getMinutes() / 60 + d.getSeconds() / 3600;
        if (d.getHours() !== now.getHours() || d.getMinutes() !== now.getMinutes()) now = d;
    }
    Timer { interval: 1000; repeat: true; running: page.active; onTriggered: page.tickClock() }

    // ---------- hours count from the midnight today began with ----------
    property real peek: -1               // the hour looked at instead of now
    property real testHour: -1           // Edit module's preview time (-1 = live)
    property string skyOverride: ""      // Edit module's preview sky ("" = the hour's own weather)
    property bool showArc: Config.getSetting("panel.horizonWeather.arc", true) !== false
    readonly property bool looking: peek >= 0 || testHour >= 0
    readonly property real here: now.getHours() + now.getMinutes() / 60
    readonly property real hour: peek >= 0 ? peek : testHour >= 0 ? testHour : here
    readonly property real skyHour: peek >= 0 ? peek : testHour >= 0 ? testHour : smoothHour
    readonly property real up: { const h = clock(today ? today.sunrise : ""); return h >= 0 ? h : Hours.UP; }
    readonly property real down: { const h = clock(today ? today.sunset : ""); return h > up ? h : Hours.DOWN; }
    readonly property bool day: hour % 24 >= up && hour % 24 <= down
    function clock(t) { const m = String(t || "").match(/(\d{1,2}):(\d{2})/); return m ? Number(m[1]) + Number(m[2]) / 60 : -1; }
    function hhmm(h) { const m = Math.round((h % 24) * 60) % 1440; return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0"); }
    function deg(v) { const n = Math.round(Number(v)); return v === "" || v === undefined || isNaN(n) ? "" : n + "°"; }
    readonly property var hours: {
        const out = [];
        days.slice(0, 3).forEach((d, i) => (d.hourly || []).forEach(x => { const h = clock(x.time); if (h >= 0) out.push({ at: i * 24 + h, temp: Number(x.temp), icon: x.icon, code: x.code }); }));
        return out;
    }
    readonly property var coming: { const i = hours.findIndex(x => x.at > here); return i < 0 ? [] : hours.slice(i, i + 6); }
    readonly property var then: {        // the forecast for the hour looked at
        if (!looking || hours.length === 0) return null;
        let i = hours.findIndex(x => x.at >= page.hour);
        if (i < 0) i = hours.length - 1;
        const b = hours[i], a = hours[Math.max(0, i - 1)], k = b.at > a.at ? Math.max(0, Math.min(1, (page.hour - a.at) / (b.at - a.at))) : 1, n = k > 0.5 ? b : a;
        return { temp: a.temp + (b.temp - a.temp) * k, sky: SmartWeatherData.conditionFromCode(n.code, n.icon) };
    }
    readonly property string sky: skyOverride !== "" ? skyOverride : then ? then.sky : SmartWeatherData.conditionFromCode(Weather.data ? Weather.data.current_code : undefined, Weather.currentIcon)

    NightHeaven {
        id: heaven
        frame: page.frame
        corners: page.corners
        running: page.active
        hour: Hours.hour(page.skyHour % 24, page.up, page.down)
        sky: page.sky
        opacity: 0
        NumberAnimation on opacity { to: 1; duration: 900; easing.type: Easing.OutCubic }
    }
    Column {
        id: rows
        width: 428
        NightRise {
            height: 312
            Item {
                id: stage
                width: 428; height: 312
                property real along: Hours.along(heaven.at)
                function line(to) { const out = []; for (let i = 0; i <= 40; i++) out.push(heaven.dome(to * i / 40)); return out; }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    visible: page.showArc
                    ShapePath { strokeColor: Qt.rgba(1, 1, 1, 0.26); strokeWidth: 1.5; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathPolyline { path: stage.line(1) } }
                    ShapePath { strokeColor: Qt.rgba(1, 1, 1, 0.9); strokeWidth: 1.5; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathPolyline { path: stage.line(Math.max(0.001, stage.along)) } }
                }
                NightText {
                    id: degrees
                    anchors.horizontalCenter: parent.horizontalCenter; y: 84; height: 112; verticalAlignment: Text.AlignVCenter
                    font.pixelSize: 112; font.letterSpacing: -5; font.features: ({ "tnum": 1 }); weight: Font.Medium
                    text: { const n = Math.round(Number(page.then ? page.then.temp : Weather.currentTemp)); return (!page.then && Weather.currentTemp === "") || isNaN(n) ? "--" : n; }
                }
                NightText { x: degrees.x + degrees.width + 4; y: 90; font.pixelSize: 56; text: "°" }
                NightText {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 202
                    width: Math.min(implicitWidth, 320)
                    color: Qt.rgba(1, 1, 1, 0.88)
                    text: {
                        const what = page.then ? SmartWeatherData.conditionLabel(page.then.sky) : Weather.data && Weather.data.current_desc || (page.today ? page.today.desc : "");
                        return [what, Location.city !== "Unknown" ? Location.city : ""].filter(x => x).join(" in ") || "No weather yet";
                    }
                }
                NightText { anchors.horizontalCenter: parent.horizontalCenter; y: 226; font.pixelSize: 13; color: Qt.rgba(1, 1, 1, 0.7); text: page.looking ? "at " + page.hhmm(page.hour) : page.today && page.today.feels_like ? "feels like " + page.deg(page.today.feels_like) : "" }
                NightText { y: 252; font.pixelSize: 13; color: Qt.rgba(1, 1, 1, 0.76); text: page.day ? "Sunrise " + page.hhmm(page.up) : "Sunset " + page.hhmm(page.down) }
                NightText { anchors.right: parent.right; y: 252; font.pixelSize: 13; color: Qt.rgba(1, 1, 1, 0.76); text: page.day ? "Sunset " + page.hhmm(page.down) : "Sunrise " + page.hhmm(page.up) }
                MouseArea {
                    anchors.fill: parent
                    onClicked: (e) => {
                        if (heaven.storming) heaven.strike(e.x - heaven.x);
                        else if (heaven.snowing) Night.gust(stage, e.x, e.y);
                    }
                }
            }
        }
        NightRise {
            turn: 1; height: page.coming.length > 0 ? 98 : 0
            Row {
                x: -6; width: parent.width + 12
                spacing: page.coming.length > 1 ? (width - page.coming.length * 54) / (page.coming.length - 1) : 0
                Repeater {
                    model: page.coming
                    Item {
                        id: hourly
                        required property var modelData
                        width: 54; height: 88
                        NightText { anchors.horizontalCenter: parent.horizontalCenter; y: 8; text: page.hhmm(hourly.modelData.at); font.pixelSize: 13; color: Night.sub }
                        NightIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 30; height: 26; text: hourly.modelData.icon; font.pixelSize: 20 }
                        NightText { anchors.horizontalCenter: parent.horizontalCenter; y: 60; text: page.deg(hourly.modelData.temp); weight: Font.Medium }
                    }
                }
            }
        }
        NightRise {
            turn: 2; height: 46
            NightPageTabs { names: ["Calendar", "Week"]; current: page.tab; onPicked: (i) => page.tab = i }
            Row {
                anchors.right: parent.right; anchors.rightMargin: -9
                visible: page.tab === 0
                NightButton { width: 32; height: 40; icon: "\u{F0141}"; onClicked: calendar.step(-1) }
                NightText { height: 40; width: 108; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: Night.sub; text: Qt.formatDate(new Date(calendar.year, calendar.month, 1), calendar.year === page.now.getFullYear() ? "MMMM" : "MMM yyyy") }
                NightButton { width: 32; height: 40; icon: "\u{F0142}"; onClicked: calendar.step(1) }
            }
        }
        NightRise {
            turn: 3; height: 206
            NightCalendar { id: calendar; now: page.now; opacity: page.tab === 0 ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 220 } } }
            Column {
                id: week
                width: 428
                opacity: page.tab === 1 ? 1 : 0; visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 220 } }
                readonly property real low: Math.min(...page.days.map(d => Number(d.min)))
                readonly property real high: Math.max(...page.days.map(d => Number(d.max)))
                function part(v) { return high > low ? (Number(v) - low) / (high - low) : 0.5; }
                Repeater {
                    model: page.days.slice(0, 5)
                    Item {
                        id: weekDay
                        required property var modelData
                        required property int index
                        width: 428; height: 41
                        NightText { width: 100; anchors.verticalCenter: parent.verticalCenter; text: weekDay.index === 0 ? "Today" : weekDay.modelData.day_full }
                        NightIcon { x: 106; width: 30; anchors.verticalCenter: parent.verticalCenter; text: weekDay.modelData.icon; font.pixelSize: 20 }
                        NightText { x: 146; width: 34; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: page.deg(weekDay.modelData.min); color: Night.sub }
                        Rectangle {
                            id: span
                            x: 190; width: 194; height: 4; radius: 2; anchors.verticalCenter: parent.verticalCenter; color: Night.hair
                            Rectangle {
                                x: parent.width * week.part(weekDay.modelData.min); width: Math.max(4, parent.width * week.part(weekDay.modelData.max) - x); height: 4; radius: 2
                                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Qt.alpha(Night.accent, 0.45) } GradientStop { position: 1; color: Night.accent } }
                            }
                        }
                        NightText { anchors.right: parent.right; width: 34; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: page.deg(weekDay.modelData.max); weight: Font.Medium }
                    }
                }
            }
        }
    }
}
