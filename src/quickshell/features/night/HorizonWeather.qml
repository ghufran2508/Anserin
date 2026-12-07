import QtQuick
import QtQuick.Shapes
import "../../"
import "."

// The Weather page in the night looks: now, the sun's way across the day, the hours and days to come.
Column {
    id: page
    property var hub
    property bool active: false
    readonly property var days: Weather.forecast || []
    readonly property var today: days.length > 0 ? days[0] : null
    property date now: new Date()
    onActiveChanged: if (active) now = new Date()
    Timer { interval: 60000; repeat: true; running: page.active; onTriggered: page.now = new Date() }

    function minutes(t) { const p = String(t || "").split(":"); return p.length === 2 ? Number(p[0]) * 60 + Number(p[1]) : -1; }
    function deg(v) { const n = Math.round(Number(v)); return isNaN(n) ? "" : n + "°"; }
    // how far the sun is along the day, or the moon along the night
    readonly property real along: {
        const up = today ? minutes(today.sunrise) : -1, down = today ? minutes(today.sunset) : -1, at = now.getHours() * 60 + now.getMinutes();
        if (up < 0 || down <= up) return 0.5;
        if (at >= up && at <= down) return (at - up) / (down - up);
        return ((at > down ? at - down : at + 1440 - down)) / (1440 - down + up);
    }
    readonly property var hours: {
        const out = [], h = now.getHours();
        for (let d = 0; d < Math.min(2, days.length) && out.length < 6; d++)
            for (const x of (days[d].hourly || [])) {
                if (d === 0 && minutes(x.time) < h * 60 - 120) continue;
                out.push(x);
                if (out.length === 6) break;
            }
        return out;
    }

    NightRise {
        height: 134
        NightNum { id: degrees; x: -6; size: 136; height: 134; text: { const n = Math.round(Number(Weather.currentTemp)); return Weather.currentTemp === "" || isNaN(n) ? "--" : n; } }
        NightNum { x: degrees.x + degrees.implicitWidth + 4; y: 8; size: 76; height: 76; weight: Font.Normal; text: "°" }
    }
    NightRise {
        turn: 1; height: 28
        NightText {
            width: parent.width; color: Night.sub
            text: {
                const what = Weather.data && Weather.data.current_desc || (page.today ? page.today.desc : "");
                const where = Location.city !== "Unknown" ? Location.city : "";
                const feels = page.today && page.today.feels_like ? "feels like " + page.deg(page.today.feels_like) : "";
                return [[what, where].filter(x => x).join(" in "), feels].filter(x => x).join(", ") || "No weather yet";
            }
        }
    }
    NightRise {
        turn: 2; height: 148
        Item {
            id: arc
            y: 20; width: parent.width; height: 120
            property real t: 0
            readonly property real goal: page.along
            onGoalChanged: t = goal
            Component.onCompleted: t = goal
            Behavior on t { NumberAnimation { duration: 1400; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } }
            function at(k) {
                const u = 1 - k, w = width, b = (a0, a1, a2, a3) => u * u * u * a0 + 3 * u * u * k * a1 + 3 * u * k * k * a2 + k * k * k * a3;
                return Qt.point(b(0.014 * w, 0.25 * w, 0.75 * w, 0.986 * w), b(112, -22, -22, 112));
            }
            function line(to) { const out = []; for (let i = 0; i <= 40; i++) out.push(at(to * i / 40)); return out; }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: Night.hair; strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathPolyline { path: arc.line(1) } }
                ShapePath { strokeColor: Night.accent; strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathPolyline { path: arc.line(Math.max(0.001, arc.t)) } }
            }
            NightStar { size: 22; readonly property point p: arc.at(arc.t); x: p.x - width / 2; y: p.y - height / 2 }
        }
    }
    NightRise {
        turn: 3; height: page.hours.length > 0 ? 104 : 0
        Row {
            id: hourRow
            width: parent.width
            spacing: page.hours.length > 1 ? (width - page.hours.length * 50) / (page.hours.length - 1) : 0
            Repeater {
                model: page.hours
                Column {
                    required property var modelData
                    width: 50; spacing: 7
                    NightText { width: 50; horizontalAlignment: Text.AlignHCenter; text: parent.modelData.time; font.pixelSize: 13; color: Night.sub }
                    NightIcon { width: 50; horizontalAlignment: Text.AlignHCenter; text: parent.modelData.icon; font.pixelSize: 21 }
                    NightText { width: 50; horizontalAlignment: Text.AlignHCenter; text: page.deg(parent.modelData.temp); weight: Font.Medium }
                }
            }
        }
    }
    Repeater {
        model: page.days.slice(1, 4)
        NightRise {
            id: day
            required property var modelData
            required property int index
            turn: 4 + index; height: 40
            NightLine { name: day.modelData.day_full; mid: day.modelData.desc; value: page.deg(day.modelData.min) + " to " + page.deg(day.modelData.max) }
        }
    }
}
