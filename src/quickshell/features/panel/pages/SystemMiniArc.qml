import QtQuick
import "../../../"

Item {
    id: ma
    property real frac: 0.3
    property color col: ThemeBackend.mauve
    implicitWidth: 46
    implicitHeight: 46
    width: 46
    height: 46

    property real anim: frac
    Behavior on anim { SpringAnimation { spring: 7; damping: 0.55 } }
    onAnimChanged: c.requestPaint()
    onColChanged: c.requestPaint()

    Canvas {
        id: c
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const cx = width * 0.5, cy = height * 0.5, r = Math.min(width, height) * 0.5 - 4.5;
            const a0 = Math.PI * 0.78, sweep = Math.PI * 1.44;
            ctx.lineCap = "round"; ctx.lineWidth = 4.0;
            ctx.strokeStyle = Qt.rgba(ThemeBackend.subtext1.r, ThemeBackend.subtext1.g, ThemeBackend.subtext1.b, 0.22);
            ctx.beginPath(); ctx.arc(cx, cy, r, a0, a0 + sweep); ctx.stroke();
            ctx.strokeStyle = ma.col;
            ctx.beginPath(); ctx.arc(cx, cy, r, a0, a0 + sweep * Math.max(0.03, ma.anim)); ctx.stroke();
        }
    }

    Text {
        anchors.centerIn: parent
        text: Math.round(ma.anim * 100) + "%"
        font.family: ThemeBackend.fontFamily
        font.pixelSize: 11
        font.weight: Font.Bold
        color: ThemeBackend.text
    }
}
