import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../"
import "."

// The night window itself. It is drawn a few times a second, at a little over half size, and the picture kept in
// between: the smoke drifts too slowly for more to be seen. `calm` keeps the last picture while something else moves.
Item {
    id: root
    property bool running: visible
    property bool calm: false
    property real radius: 30
    property real seed: 2.3
    property real quality: 0.55
    property string edge: ""             // "left" | "right" (places optional corner stars on the 2 rounded corners only)
    readonly property real pad: 36
    readonly property real dots: { const w = QsWindow.window, m = w && w.screen ? Hyprland.monitorFor(w.screen) : null; return m && m.scale > 0 ? m.scale : 1; }

    ShaderEffect {
        id: sky
        anchors.fill: parent; anchors.margins: -root.pad
        property vector2d size: Qt.vector2d(width, height)
        property color accent: Night.accent
        property real time: 0
        property real pad: root.pad
        property real radius: root.radius
        property real seed: root.seed
        property real rimAmt: Night.horizon.rim
        property real waveAmt: Night.horizon.wave
        fragmentShader: Night.shaders + "sky.frag.qsb"
        onWidthChanged: { shot.scheduleUpdate(); constel.requestPaint(); }
        onHeightChanged: { shot.scheduleUpdate(); constel.requestPaint(); }
        onAccentChanged: { shot.scheduleUpdate(); constel.requestPaint(); }
        onRimAmtChanged: shot.scheduleUpdate()
        onWaveAmtChanged: shot.scheduleUpdate()
    }
    ShaderEffectSource {
        id: shot
        anchors.fill: sky
        sourceItem: sky
        hideSource: true
        live: false
        smooth: true
        textureSize: Qt.size(Math.max(1, Math.round(width * root.dots * root.quality)), Math.max(1, Math.round(height * root.dots * root.quality)))
    }
    // Crisp upper-sky constellation filigree (75%): painted once on size/accent change, 0% idle CPU/GPU.
    Canvas {
        id: constel
        anchors.fill: parent
        visible: width >= 120 && height >= 120
        renderStrategy: Canvas.Cooperative
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (width < 120 || height < 120) return;
            let rng = Math.max(1, Math.round(root.seed * 997.3));
            function rand() { rng = (rng * 16807) % 2147483647; return (rng - 1) / 2147483646; }
            const pts = [];
            for (let i = 0; i < 24; i++) {
                pts.push({
                    x: 0.11 + rand() * 0.78,
                    y: 0.05 + rand() * 0.44,
                    r: 0.9 + rand() * 0.9
                });
            }
            const links = [];
            for (let i = 0; i < pts.length; i++) {
                let best = -1, bestD = 0.24;
                for (let j = i + 1; j < pts.length; j++) {
                    const d = Math.hypot(pts[i].x - pts[j].x, (pts[i].y - pts[j].y) * 1.45);
                    if (d > 0.065 && d < bestD) { bestD = d; best = j; }
                }
                if (best >= 0 && links.length < 10) links.push([pts[i], pts[best]]);
            }
            const acc = Night.accent;
            const ar = Math.round(acc.r * 255), ag = Math.round(acc.g * 255), ab = Math.round(acc.b * 255);
            ctx.strokeStyle = "rgba(" + ar + "," + ag + "," + ab + ",0.17)";
            ctx.lineWidth = 0.9;
            // Keep a crisp ~2.5px gap between each constellation line and its star dots (never touching!)
            for (let k = 0; k < links.length; k++) {
                const a = links[k][0], b = links[k][1];
                const x1 = a.x * width, y1 = a.y * height;
                const x2 = b.x * width, y2 = b.y * height;
                const dx = x2 - x1, dy = y2 - y1;
                const len = Math.hypot(dx, dy);
                const g1 = a.r + 2.5, g2 = b.r + 2.5;
                if (len <= g1 + g2 + 4) continue;
                const ux = dx / len, uy = dy / len;
                ctx.beginPath();
                ctx.moveTo(x1 + ux * g1, y1 + uy * g1);
                ctx.lineTo(x2 - ux * g2, y2 - uy * g2);
                ctx.stroke();
            }
            const used = new Set();
            for (let k = 0; k < links.length; k++) { used.add(links[k][0]); used.add(links[k][1]); }
            used.forEach(p => {
                ctx.fillStyle = "rgba(" + Math.round(ar * 0.45 + 140) + "," + Math.round(ag * 0.45 + 140) + "," + Math.round(ab * 0.45 + 140) + ",0.62)";
                ctx.beginPath();
                ctx.arc(p.x * width, p.y * height, p.r, 0, Math.PI * 2);
                ctx.fill();
            });
        }
        Component.onCompleted: requestPaint()
    }
    // Optional steady 4-point stars ONLY on the 2 exposed rounded corners (0% idle CPU/GPU)
    NightStar {
        visible: root.edge !== "" && Night.horizon.cornerStars > 0.01
        opacity: Night.horizon.cornerStars
        size: 10 + 5 * Night.horizon.cornerStars
        accent: Night.shadeMain
        x: (root.edge === "left" ? root.width - 9 : 9) - width / 2
        y: 9 - height / 2
    }
    NightStar {
        visible: root.edge !== "" && Night.horizon.cornerStars > 0.01
        opacity: Night.horizon.cornerStars
        size: 10 + 5 * Night.horizon.cornerStars
        accent: Night.pale
        x: (root.edge === "left" ? root.width - 9 : 9) - width / 2
        y: root.height - 9 - height / 2
    }
    Timer {
        interval: 280; repeat: true
        running: root.running && root.visible && !root.calm
        onTriggered: { sky.time += 0.28; shot.scheduleUpdate(); }
    }
    // an occasional shooting star across the open window's sky, behind the content
    Item {
        id: streak
        visible: opacity > 0
        opacity: 0
        width: 110; height: 2
        property real travel: 0
        rotation: 24
        Rectangle {
            x: streak.travel; width: parent.width; height: parent.height; radius: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0) }
                GradientStop { position: 0.7; color: Qt.alpha(Night.pale, 0.65) }
                GradientStop { position: 1; color: "#ffffff" }
            }
        }
        SequentialAnimation {
            id: shootAnim
            ParallelAnimation {
                NumberAnimation { target: streak; property: "travel"; from: 0; to: Math.max(120, root.width * 0.34); duration: 900; easing.type: Easing.InOutQuad }
                SequentialAnimation {
                    NumberAnimation { target: streak; property: "opacity"; from: 0; to: 0.9; duration: 280; easing.type: Easing.OutQuad }
                    NumberAnimation { target: streak; property: "opacity"; to: 0; duration: 620; easing.type: Easing.InQuad }
                }
            }
        }
    }
    Timer {
        id: shootTimer
        interval: 8500; repeat: true
        running: root.running && root.visible && !root.calm
        onTriggered: {
            interval = 7000 + Math.round(Math.random() * 11000);
            streak.x = root.width * (0.15 + Math.random() * 0.45);
            streak.y = 30 + Math.random() * Math.min(190, Math.max(40, root.height * 0.3));
            shootAnim.restart();
        }
    }
    onVisibleChanged: if (visible) shot.scheduleUpdate(); else shootAnim.stop()
}
