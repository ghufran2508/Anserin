import QtQuick
import QtQuick.Effects
import "AgEase.js" as E

// The big "Good night, Mo" over the mark: letters come in (one by one or all at once, from above or below, with or
// without a bounce); the name is bold white and the line takes on a soft blue glow once it is in. Pure function of t.
Item {
    id: g

    property real t: 0
    property real startT: 0
    property string greeting: "Good morning,"
    property string name: ""
    property string fontFamily: "Google Sans"
    property real fontSize: 58
    property real stagger: 26            // ms between letters (0 = the whole line at once)
    property real duration: 520
    property real overshoot: 2.2         // 0 = no bounce
    property real drop: 38               // where letters come from: above (+) or below (-)
    property real scaleFrom: 1.35
    property real sheenStart: -1         // ms; a soft light runs left to right through the letters (-1 = none)
    property real sheenMs: 650
    property real charge: 0              // 0..1: the glow grows (the intro's wind-up before the burst)

    // where the light is, in row pixels (off to the left before, off to the right after)
    readonly property real sheenX: sheenStart < 0 ? -1e6
        : -120 + (row.width + 240) * E.inOutSine(E.seg(t, sheenStart, sheenStart + sheenMs))

    readonly property var letters: {
        const out = [];
        for (const ch of greeting) out.push({ ch: ch, name: false });
        if (name.length) {
            out.push({ ch: " ", name: false });
            for (const ch of name) out.push({ ch: ch, name: true });
        }
        return out;
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    width: implicitWidth
    height: implicitHeight
    visible: t >= startT

    Row {
        id: row
        layer.enabled: g.visible
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#5B8DEF"
            shadowBlur: 1.0
            shadowOpacity: Math.min(1, 0.7 * E.seg(g.t, g.startT + 200, g.startT + 900) + 0.3 * g.charge)
            shadowScale: 1 + 0.04 * g.charge
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
            autoPaddingEnabled: true
        }
        Repeater {
            model: g.letters.length
            delegate: Text {
                id: ch
                required property int index
                readonly property var l: g.letters[index]
                readonly property real p: E.seg(g.t, g.startT + index * g.stagger, g.startT + index * g.stagger + g.duration)
                readonly property real b: g.overshoot > 0 ? E.outBack(p, g.overshoot) : E.outCubic(p)
                readonly property real lit: Math.exp(-Math.pow((x + width / 2 - g.sheenX) / 70, 2))
                text: l.ch
                color: l.name ? "#FFFFFF" : Qt.tint("#C6D3EE", Qt.alpha("#FFFFFF", 0.85 * lit))
                opacity: Math.min(1, p * 1.8)
                font.family: g.fontFamily
                font.pixelSize: g.fontSize
                font.weight: l.name ? Font.DemiBold : Font.Light
                transform: [
                    Scale { origin.x: ch.width / 2; origin.y: ch.height; xScale: (g.scaleFrom - (g.scaleFrom - 1) * ch.b) * (1 + 0.03 * ch.lit); yScale: xScale },
                    Translate { y: -g.drop * (1 - ch.b) - 3 * ch.lit }
                ]
            }
        }
    }
}
