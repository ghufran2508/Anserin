import QtQuick

Item {
    id: topBarHole
    required property var host
    required property Item container

    property int barThickness: 48
    property string bp: host.barPosition
    property bool activeBar: !host.isBarEffectivelyHidden

    property bool overlapTopLeft: host.currentActive !== "hidden" && container.x < 10 && container.y < barThickness
    property bool overlapTopRight: host.currentActive !== "hidden" && (container.x + container.width) > (host.width - 10) && container.y < barThickness
    property bool overlapBottomLeft: host.currentActive !== "hidden" && container.x < 10 && (container.y + container.height) > (host.height - barThickness)
    property bool overlapBottomRight: host.currentActive !== "hidden" && (container.x + container.width) > (host.width - 10) && (container.y + container.height) > (host.height - barThickness)

    x: {
        if (!activeBar) return 0;
        if (bp === "left") return 0;
        if (bp === "right") return host.width - barThickness;
        if (overlapTopLeft && bp === "top") return container.width;
        if (overlapBottomLeft && bp === "bottom") return container.width;
        return 0;
    }

    y: {
        if (!activeBar) return 0;
        if (bp === "top") return 0;
        if (bp === "bottom") return host.height - barThickness;
        if (overlapTopLeft && bp === "left") return container.height;
        if (overlapTopRight && bp === "right") return container.height;
        return 0;
    }

    width: {
        if (!activeBar) return 0;
        if (bp === "left" || bp === "right") return barThickness;
        let w = host.width;
        if (overlapTopLeft && bp === "top") w -= container.width;
        if (overlapTopRight && bp === "top") w -= container.width;
        if (overlapBottomLeft && bp === "bottom") w -= container.width;
        if (overlapBottomRight && bp === "bottom") w -= container.width;
        return Math.max(0, w);
    }

    height: {
        if (!activeBar) return 0;
        if (bp === "top" || bp === "bottom") return barThickness;
        let h = host.height;
        if (overlapTopLeft && bp === "left") h -= container.height;
        if (overlapBottomLeft && bp === "left") h -= container.height;
        if (overlapTopRight && bp === "right") h -= container.height;
        if (overlapBottomRight && bp === "right") h -= container.height;
        return Math.max(0, h);
    }

    Behavior on x {
        enabled: host.currentActive !== "hidden" && !host.disableMorph
        NumberAnimation { duration: host.morphDuration; easing.type: Easing.OutCubic }
    }
    Behavior on y {
        enabled: host.currentActive !== "hidden" && !host.disableMorph
        NumberAnimation { duration: host.morphDuration; easing.type: Easing.OutCubic }
    }
    Behavior on width {
        enabled: host.currentActive !== "hidden" && !host.disableMorph
        NumberAnimation { duration: host.morphDuration; easing.type: Easing.OutCubic }
    }
    Behavior on height {
        enabled: host.currentActive !== "hidden" && !host.disableMorph
        NumberAnimation { duration: host.morphDuration; easing.type: Easing.OutCubic }
    }
}
