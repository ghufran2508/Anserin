import QtQuick
import "../../../../../"

// Call Duck with a smooth white chest displaying the active reviewer's emblem.
Item {
    id: badge
    property string reviewerLogo: "antigravity"

    readonly property string rootDir: Caching.anserinDir ? Caching.anserinDir.replace(/\/src\/?$/, "") : ""
    readonly property string duckUrl: rootDir !== "" ? ("file://" + rootDir + "/src/assets/reports/duck-chest-clean.svg") : ""
    readonly property string logoFile: {
        const key = String(reviewerLogo || "").toLowerCase().trim();
        if (key === "claude") return "reviewer-claude.svg";
        if (key === "antigravity") return "reviewer-antigravity.svg";
        if (key === "opencode") return "reviewer-opencode.svg";
        return "";
    }
    readonly property string logoUrl: (rootDir !== "" && logoFile !== "")
        ? ("file://" + rootDir + "/src/assets/reports/" + logoFile)
        : ""

    implicitWidth: 82
    implicitHeight: 78
    width: implicitWidth
    height: implicitHeight

    Image {
        id: duckImg
        anchors.fill: parent
        source: badge.duckUrl
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        asynchronous: true
        sourceSize.width: Math.max(1, Math.round(width * 2))
        sourceSize.height: Math.max(1, Math.round(height * 2))
    }

    // Reviewer emblem placed directly on the duck's clean white chest (viewBox 90 42 260 248 -> chest ~267, 195)
    Image {
        visible: badge.logoUrl !== "" && duckImg.status === Image.Ready
        readonly property real paintW: duckImg.paintedWidth > 0 ? duckImg.paintedWidth : badge.width
        readonly property real paintH: duckImg.paintedHeight > 0 ? duckImg.paintedHeight : badge.height
        readonly property real offX: (badge.width - paintW) * 0.5
        readonly property real offY: (badge.height - paintH) * 0.5

        width: Math.round(paintW * 0.205)
        height: width
        x: Math.round(offX + paintW * 0.680 - width * 0.5)
        y: Math.round(offY + paintH * 0.618 - height * 0.5)
        rotation: -5
        source: badge.logoUrl
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        asynchronous: true
        sourceSize.width: Math.max(1, Math.round(width * 2))
        sourceSize.height: Math.max(1, Math.round(height * 2))
    }
}
