import QtQuick
import QtQuick.Layouts
import "../../../"

// Minimal Weather's Atmosphere cards (Overview page): three cards for today:
// 1. wind: a compass with flowing lines and the direction it blows to (no pointer while the direction is unknown),
// 2. humidity in a glass with gentle waves, plus feels-like on a cool-to-hot bar,
// 3. rain chance as a ring, with sunrise and sunset.
// The canvases repaint about 20 times a second while `active`, and not at all otherwise.
RowLayout {
    id: deck

    property real vfxTime: 0
    property real windSpeed: 0
    property string windUnit: "m/s"
    property real windDeg: -1               // where the wind blows from, in degrees; < 0 = unknown
    readonly property bool hasWindDir: windDeg >= 0
    property int humidity: 58
    property real temp: 30
    property real feelsLike: 32
    property int rainPop: 10
    property string sunrise: "--:--"
    property string sunset: "--:--"
    property bool active: true

    readonly property bool isLight: ThemeBackend.isLightTheme
    function readableTint(c) {
        if (!c) return "#81d3dd";
        const lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
        if (!isLight && lum < 0.34) return Qt.lighter(c, 1.55);
        if (isLight && lum > 0.68) return Qt.darker(c, 1.45);
        return c;
    }
    readonly property color cAccent: readableTint(ThemeBackend.mauve)
    // the second tone is the same hue, a shade apart (one accent per page); the feels-like bar keeps its
    // cool-to-hot colours because they mean something
    readonly property color cAccent2: isLight ? Qt.darker(cAccent, 1.25) : Qt.lighter(cAccent, 1.25)
    readonly property color cGreen: readableTint(ThemeBackend.green)
    readonly property color cYellow: readableTint(ThemeBackend.yellow)
    readonly property color cPeach: readableTint(ThemeBackend.peach)
    readonly property color cRed: readableTint(ThemeBackend.red)
    readonly property color cSurf0: ThemeBackend.surface0
    readonly property color cSurf1: ThemeBackend.surface1
    readonly property color cOutline: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.48)

    function cardinalOf(deg) {
        const dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"];
        return dirs[Math.round((((deg % 360) + 360) % 360) / 45) % 8];
    }

    function repaintAll() {
        windCanvas.requestPaint();
        humWaveCanvas.requestPaint();
        rainRingCanvas.requestPaint();
    }
    property real paintClock: 0
    FrameAnimation {
        running: deck.active && deck.visible
        onTriggered: {
            const dt = Math.min(0.05, Math.max(0.004, frameTime));
            deck.vfxTime += dt;
            deck.paintClock += dt;
            if (deck.paintClock >= 1 / 20) { deck.paintClock = 0; deck.repaintAll(); }
        }
    }
    onWindSpeedChanged: repaintAll()
    onWindDegChanged: repaintAll()
    onHumidityChanged: repaintAll()
    onRainPopChanged: repaintAll()

    spacing: 10

    // ── CARD 1: WIND STREAMLINE AEROSPACE COMPASS ──
    Rectangle {
        Layout.fillWidth: true; Layout.fillHeight: true; radius: 16
        color: deck.cSurf1
        border.width: 1; border.color: deck.cOutline
        clip: true

        Canvas {
            id: windCanvas
            anchors.fill: parent
            onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d"); ctx.clearRect(0, 0, width, height);
                const cx = windCol.x + windDialBox.x + windDialBox.width * 0.5;
                const cy = windCol.y + windDialBox.y + windDialBox.height * 0.5;
                const r  = windDialBox.dialR;
                if (r <= 10) return;
                const t  = deck.vfxTime;
                const flutter = Math.sin(t * 2.2) * 5.2 + Math.cos(t * 3.8) * 2.4;
                // the lines flow the way the wind goes (towards windDeg + 180); a calm sideways drift when unknown
                const goDeg = deck.hasWindDir ? deck.windDeg + 180.0 : 90.0;
                const rad = (goDeg + flutter - 90.0) * Math.PI / 180.0;
                const spd = 0.25 + Math.min(1.5, deck.windSpeed / 12.0) * 0.48;

                const bgG = ctx.createRadialGradient(cx, cy, r * 0.2, cx, cy, r * 1.45);
                bgG.addColorStop(0.0, Qt.rgba(deck.cAccent.r, deck.cAccent.g, deck.cAccent.b, 0.15));
                bgG.addColorStop(1.0, "transparent");
                ctx.fillStyle = bgG; ctx.fillRect(0, 0, width, height);

                ctx.save(); ctx.translate(cx, cy); ctx.rotate(rad);
                for (let i = 0; i < 9; i++) {
                    const lane = (i - 4) * (r * 0.23);
                    const phase = ((t * spd + i * 0.37) % 1.0);
                    const sx = -r * 1.32 + phase * (r * 2.64);
                    const len = 18 + (i % 3) * 8;
                    const env = Math.sin(phase * Math.PI);
                    const curve = Math.sin(phase * Math.PI * 2.0 + i) * 3.0;
                    const lg = ctx.createLinearGradient(sx - len, lane, sx, lane);
                    lg.addColorStop(0.0, "transparent");
                    lg.addColorStop(0.65, Qt.rgba(deck.cAccent.r, deck.cAccent.g, deck.cAccent.b, env * 0.38));
                    lg.addColorStop(1.0, Qt.rgba(deck.cAccent2.r, deck.cAccent2.g, deck.cAccent2.b, env * 0.58));
                    ctx.strokeStyle = lg; ctx.lineWidth = (i % 2 === 0) ? 1.5 : 1.0; ctx.lineCap = "round";
                    ctx.beginPath(); ctx.moveTo(sx - len, lane); ctx.quadraticCurveTo(sx - len * 0.5, lane + curve, sx, lane); ctx.stroke();
                }
                ctx.restore();

                ctx.fillStyle = Qt.rgba(deck.cSurf0.r, deck.cSurf0.g, deck.cSurf0.b, 0.82);
                ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.fill();
                ctx.strokeStyle = deck.cOutline; ctx.lineWidth = 1.1;
                ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.stroke();

                for (let k = 0; k < 36; k++) {
                    const a = k * Math.PI / 18.0 - Math.PI * 0.5;
                    const major = (k % 9 === 0), mid = (k % 3 === 0);
                    const r0 = r - (major ? 6.5 : (mid ? 4.2 : 2.5));
                    ctx.strokeStyle = (k === 0) ? deck.cAccent : Qt.rgba(ThemeBackend.subtext1.r, ThemeBackend.subtext1.g, ThemeBackend.subtext1.b, major ? 0.72 : (mid ? 0.36 : 0.18));
                    ctx.lineWidth = major ? 1.6 : 1.0;
                    ctx.beginPath();
                    ctx.moveTo(cx + Math.cos(a) * r0, cy + Math.sin(a) * r0);
                    ctx.lineTo(cx + Math.cos(a) * (r - 1.2), cy + Math.sin(a) * (r - 1.2));
                    ctx.stroke();
                }

                const gp = (t * 0.55) % 1.0;
                ctx.strokeStyle = Qt.rgba(deck.cAccent.r, deck.cAccent.g, deck.cAccent.b, (1.0 - gp) * 0.36);
                ctx.lineWidth = 1.2;
                ctx.beginPath(); ctx.arc(cx, cy, 22 + gp * Math.max(4, r - 24), 0, Math.PI * 2); ctx.stroke();

                if (!deck.hasWindDir) return;
                ctx.save(); ctx.translate(cx, cy); ctx.rotate(rad + Math.PI * 0.5);
                ctx.strokeStyle = Qt.rgba(ThemeBackend.subtext1.r, ThemeBackend.subtext1.g, ThemeBackend.subtext1.b, 0.45);
                ctx.lineWidth = 2.0; ctx.lineCap = "round";
                ctx.beginPath(); ctx.moveTo(0, 22); ctx.lineTo(0, r - 8.5); ctx.stroke();
                ctx.fillStyle = deck.cAccent;
                ctx.beginPath(); ctx.moveTo(0, -(r - 7)); ctx.lineTo(-4.8, -(r - 17)); ctx.lineTo(0, -(r - 14.5)); ctx.lineTo(4.8, -(r - 17)); ctx.closePath(); ctx.fill();
                ctx.restore();
            }
        }

        ColumnLayout {
            id: windCol
            anchors.fill: parent; anchors.margins: 10; spacing: 2
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: false
                Text { text: "Wind"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: ThemeBackend.text }
                Item { Layout.fillWidth: true }
                Rectangle {
                    visible: deck.hasWindDir
                    Layout.preferredHeight: 16; Layout.preferredWidth: windDirTxt.implicitWidth + 10; radius: 8
                    color: Qt.rgba(deck.cAccent.r, deck.cAccent.g, deck.cAccent.b, 0.18)
                    Text { id: windDirTxt; anchors.centerIn: parent; text: deck.cardinalOf(deck.windDeg); font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.Bold; color: deck.cAccent }
                }
            }
            Item {
                id: windDialBox
                Layout.fillWidth: true; Layout.fillHeight: true
                readonly property real dialR: Math.max(0, Math.min(width, height) * 0.47)
                readonly property real labelR: Math.max(29, dialR - 14.0)
                Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -parent.labelR; text: "N"; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.Bold; color: deck.cAccent }
                Text { anchors.centerIn: parent; anchors.verticalCenterOffset:  parent.labelR; text: "S"; font.family: ThemeBackend.fontFamily; font.pixelSize: 7; font.weight: Font.DemiBold; color: ThemeBackend.subtext1 }
                Text { anchors.centerIn: parent; anchors.horizontalCenterOffset: -parent.labelR; text: "W"; font.family: ThemeBackend.fontFamily; font.pixelSize: 7; font.weight: Font.DemiBold; color: ThemeBackend.subtext1 }
                Text { anchors.centerIn: parent; anchors.horizontalCenterOffset:  parent.labelR; text: "E"; font.family: ThemeBackend.fontFamily; font.pixelSize: 7; font.weight: Font.DemiBold; color: ThemeBackend.subtext1 }
                Rectangle {
                    anchors.centerIn: parent; width: 44; height: 44; radius: 22
                    color: deck.cSurf0; border.width: 1.2; border.color: Qt.rgba(deck.cAccent.r, deck.cAccent.g, deck.cAccent.b, 0.45)
                    Column {
                        anchors.centerIn: parent
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: deck.windSpeed.toFixed(1); font.family: ThemeBackend.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: ThemeBackend.text }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: deck.windUnit; font.family: ThemeBackend.fontFamily; font.pixelSize: 7; color: ThemeBackend.subtext1 }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: false
                Text { text: deck.windSpeed >= 10 ? "Breezy" : "Gentle"; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.DemiBold; color: deck.cAccent }
                Item { Layout.fillWidth: true }
            }
        }
    }

    // ── CARD 2: 3-LAYER LIQUID GLASS HUMIDITY + FEELS-LIKE CAPSULE ──
    Rectangle {
        Layout.fillWidth: true; Layout.fillHeight: true; radius: 16
        color: deck.cSurf1; border.width: 1; border.color: deck.cOutline; clip: true

        Canvas {
            id: humWaveCanvas; anchors.fill: parent
            onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d"); ctx.clearRect(0, 0, width, height);
                const t = deck.vfxTime;
                const frac = Math.max(0.22, Math.min(0.88, deck.humidity / 100.0));
                const baseLvl = height * (1.0 - frac * 0.72);

                const drawLayer = (yOff, k1, sp1, aTop, aBot, col) => {
                    const g = ctx.createLinearGradient(0, baseLvl + yOff - 6, 0, height);
                    g.addColorStop(0.0, Qt.rgba(col.r, col.g, col.b, aTop));
                    g.addColorStop(1.0, Qt.rgba(col.r, col.g, col.b, aBot));
                    ctx.fillStyle = g;
                    ctx.beginPath(); ctx.moveTo(0, height);
                    for (let x = 0; x <= width; x += 4) {
                        ctx.lineTo(x, baseLvl + yOff + Math.sin(x * k1 + t * sp1) * 4.0);
                    }
                    ctx.lineTo(width, height); ctx.closePath(); ctx.fill();
                };
                drawLayer(-3, 0.032, -1.45, 0.22, 0.07, deck.cAccent2);
                drawLayer( 0, 0.044,  2.10, 0.28, 0.10, deck.cAccent);
                drawLayer( 5, 0.052,  2.75, 0.34, 0.18, deck.cAccent);

                ctx.strokeStyle = deck.isLight ? Qt.rgba(deck.cAccent.r, deck.cAccent.g, deck.cAccent.b, 0.55) : Qt.rgba(1, 1, 1, 0.42);
                ctx.lineWidth = 1.4; ctx.beginPath();
                for (let x = 0; x <= width; x += 4) {
                    const y = baseLvl + 5 + Math.sin(x * 0.052 + t * 2.75) * 4.0;
                    if (x === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                }
                ctx.stroke();

                for (let b = 0; b < 7; b++) {
                    const prog = ((t * (0.20 + (b % 3) * 0.07) + b * 0.19) % 1.0);
                    const bx = width * (0.12 + ((b * 0.137) % 0.78)) + Math.sin(t * 2.0 + b * 1.9) * 3.5;
                    const by = height - 24 - prog * Math.max(12, (height - baseLvl - 28));
                    if (by > baseLvl + 8) {
                        ctx.fillStyle = Qt.rgba(1, 1, 1, Math.sin(prog * Math.PI) * 0.38);
                        ctx.beginPath(); ctx.arc(bx, by, 1.3 + (b % 2) * 0.8, 0, Math.PI * 2); ctx.fill();
                    }
                }
            }
        }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 10; spacing: 4
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: false
                Text { text: "Humidity"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: ThemeBackend.text }
                Item { Layout.fillWidth: true }
                Rectangle {
                    Layout.preferredHeight: 16; Layout.preferredWidth: dewTxt.implicitWidth + 10; radius: 8
                    color: Qt.rgba(deck.cSurf0.r, deck.cSurf0.g, deck.cSurf0.b, 0.78)
                    Text { id: dewTxt; anchors.centerIn: parent; text: "Dew " + Math.round(deck.temp - (100 - deck.humidity) / 5.0) + "°"; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.DemiBold; color: ThemeBackend.subtext0 }
                }
            }
            Row {
                spacing: 5
                Text { id: humNum; text: deck.humidity + "%"; font.family: ThemeBackend.fontFamily; font.pixelSize: 28; font.weight: Font.Bold; color: deck.cAccent }
                Text { anchors.baseline: humNum.baseline; text: deck.humidity >= 75 ? "Humid" : (deck.humidity >= 50 ? "Comfy" : "Dry"); font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.DemiBold; color: ThemeBackend.subtext0 }
            }
            Item { Layout.fillHeight: true }
            Rectangle {
                Layout.fillWidth: true; Layout.fillHeight: false; Layout.preferredHeight: 36; radius: 11
                color: Qt.rgba(deck.cSurf0.r, deck.cSurf0.g, deck.cSurf0.b, 0.78)
                border.width: 1; border.color: deck.cOutline
                ColumnLayout {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; anchors.topMargin: 5; anchors.bottomMargin: 6; spacing: 4
                    RowLayout {
                        Layout.fillWidth: true; Layout.fillHeight: false; spacing: 4
                        Text { text: "󰔏"; font.family: ThemeBackend.iconFont; font.pixelSize: 10; color: deck.cAccent }
                        Text { text: "Feels Like"; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.DemiBold; color: ThemeBackend.subtext0 }
                        Item { Layout.fillWidth: true }
                        Text { text: Math.round(deck.feelsLike) + "°"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: ThemeBackend.text }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 6; radius: 3
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: deck.cGreen }
                            GradientStop { position: 0.45; color: deck.cYellow }
                            GradientStop { position: 0.78; color: deck.cPeach }
                            GradientStop { position: 1.0; color: deck.cRed }
                        }
                        Rectangle {
                            x: Math.max(0, Math.min(parent.width - 10, parent.width * Math.max(0, Math.min(1, (deck.feelsLike - 10) / 35.0)) - 5))
                            anchors.verticalCenter: parent.verticalCenter
                            width: 10; height: 10; radius: 5
                            color: ThemeBackend.base; border.width: 2; border.color: ThemeBackend.text
                        }
                    }
                }
            }
        }
    }

    // ── CARD 3: LUMINOUS PRECIPITATION / DAYLIGHT AURA ──
    Rectangle {
        Layout.fillWidth: true; Layout.fillHeight: true; radius: 16
        color: deck.cSurf1; border.width: 1; border.color: deck.cOutline; clip: true

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 10; spacing: 4
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: false
                Text { text: "Rain Chance"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: ThemeBackend.text }
                Item { Layout.fillWidth: true }
                Rectangle {
                    Layout.preferredHeight: 16; Layout.preferredWidth: rTag.implicitWidth + 10; radius: 8
                    color: Qt.rgba(deck.cAccent.r, deck.cAccent.g, deck.cAccent.b, 0.18)
                    Text { id: rTag; anchors.centerIn: parent; text: deck.rainPop <= 25 ? "Dry" : (deck.rainPop <= 60 ? "Possible" : "Likely"); font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.Bold; color: deck.cAccent }
                }
            }
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Canvas {
                    id: rainRingCanvas; anchors.fill: parent
                    onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d"); ctx.clearRect(0, 0, width, height);
                        const cx = width * 0.5, cy = height * 0.5, r = Math.min(width, height) * 0.42;
                        if (r <= 8) return;
                        const pulse = 1.0 + 0.035 * Math.sin(deck.vfxTime * 2.2);
                        const g = ctx.createRadialGradient(cx, cy, r * 0.3, cx, cy, r * 1.35);
                        g.addColorStop(0.0, Qt.rgba(deck.cAccent2.r, deck.cAccent2.g, deck.cAccent2.b, 0.20));
                        g.addColorStop(1.0, "transparent");
                        ctx.fillStyle = g; ctx.fillRect(0, 0, width, height);

                        ctx.strokeStyle = Qt.rgba(ThemeBackend.subtext1.r, ThemeBackend.subtext1.g, ThemeBackend.subtext1.b, 0.22);
                        ctx.lineWidth = 5; ctx.beginPath(); ctx.arc(cx, cy, r * pulse, 0, Math.PI * 2); ctx.stroke();

                        const frac = Math.max(0.05, Math.min(1.0, deck.rainPop / 100.0));
                        ctx.strokeStyle = deck.cAccent2; ctx.lineWidth = 5; ctx.lineCap = "round";
                        ctx.beginPath(); ctx.arc(cx, cy, r * pulse, -Math.PI * 0.5, -Math.PI * 0.5 + frac * Math.PI * 2); ctx.stroke();
                    }
                }
                Column {
                    anchors.centerIn: parent; spacing: 1
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: deck.rainPop + "%"; font.family: ThemeBackend.fontFamily; font.pixelSize: 20; font.weight: Font.Bold; color: ThemeBackend.text }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "RAIN"; font.family: ThemeBackend.fontFamily; font.pixelSize: 7; font.weight: Font.Bold; color: deck.cAccent2 }
                }
            }
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: false
                Text { text: "󰖜 " + deck.sunrise; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; color: ThemeBackend.subtext0 }
                Item { Layout.fillWidth: true }
                Text { text: "󰖛 " + deck.sunset; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; color: ThemeBackend.subtext0 }
            }
        }
    }
}
