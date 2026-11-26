import QtQuick
import "../../"
import "../../ui"

// Dock background surface, Liquid Glass backdrop, attached edge corner fillers, and concave corner fillets.
Item {
    id: dockBgWrapper
    required property var hostWin
    required property var hostContainer
    required property var hostTransform

    anchors.fill: parent
    visible: hostWin.isRevealed || (hostWin.sameSideAsBar ? hostContainer.revealProgress > 0.001 : Math.abs((hostWin.isVertical ? hostTransform.x : hostTransform.y) - hostContainer.hideOffset) > 0.1)
    opacity: hostWin.dockOpacity
    layer.enabled: hostWin.dockOpacity < 1.0

    Rectangle {
        id: dockBg
        anchors.fill: parent
        radius: hostContainer.dynamicCornerRadius
        color: dockGlass.active ? "transparent" : ThemeBackend.base
        WallpaperBlur {
            id: dockGlass
            anchors.fill: parent
            radius: parent.radius
            readonly property real attachedRadius: radius * (1 - hostContainer.outerCornerProgress)
            topLeftRadius: hostWin.dockPosition === "top" || hostWin.dockPosition === "left" ? attachedRadius : radius
            topRightRadius: hostWin.dockPosition === "top" || hostWin.dockPosition === "right" ? attachedRadius : radius
            bottomLeftRadius: hostWin.dockPosition === "bottom" || hostWin.dockPosition === "left" ? attachedRadius : radius
            bottomRightRadius: hostWin.dockPosition === "bottom" || hostWin.dockPosition === "right" ? attachedRadius : radius
        }
        border.width: (hostWin.dockFloating || hostWin.editMode || hostContainer.outerCornerProgress < 0.99) ? 1 : 0
        border.color: (hostWin.dockFloating || hostWin.editMode || hostContainer.outerCornerProgress < 0.99) ? Qt.alpha(ThemeBackend.surface1, 0.4 * (1.0 - hostContainer.outerCornerProgress * 0.5)) : "transparent"
        clip: true

        Rectangle {
            visible: hostContainer.outerCornerProgress > 0.001 && hostWin.dockPosition === "bottom" && hostWin.outerCornerRadius > 0.5 && (!hostWin.sameSideAsBar || hostContainer.height >= hostWin.outerCornerRadius)
            opacity: hostContainer.outerCornerProgress * (hostWin.sameSideAsBar ? hostContainer.revealProgress : 1.0)
            x: 0; y: parent.height - hostWin.outerCornerRadius
            width: hostWin.outerCornerRadius; height: hostWin.outerCornerRadius
            color: dockGlass.active ? "transparent" : ThemeBackend.base
        }
        Rectangle {
            visible: hostContainer.outerCornerProgress > 0.001 && hostWin.dockPosition === "bottom" && hostWin.outerCornerRadius > 0.5 && (!hostWin.sameSideAsBar || hostContainer.height >= hostWin.outerCornerRadius)
            opacity: hostContainer.outerCornerProgress * (hostWin.sameSideAsBar ? hostContainer.revealProgress : 1.0)
            x: parent.width - hostWin.outerCornerRadius; y: parent.height - hostWin.outerCornerRadius
            width: hostWin.outerCornerRadius; height: hostWin.outerCornerRadius
            color: dockGlass.active ? "transparent" : ThemeBackend.base
        }
        Rectangle {
            visible: hostContainer.outerCornerProgress > 0.001 && hostWin.dockPosition === "top" && hostWin.outerCornerRadius > 0.5 && (!hostWin.sameSideAsBar || hostContainer.height >= hostWin.outerCornerRadius)
            opacity: hostContainer.outerCornerProgress * (hostWin.sameSideAsBar ? hostContainer.revealProgress : 1.0)
            x: 0; y: 0
            width: hostWin.outerCornerRadius; height: hostWin.outerCornerRadius
            color: dockGlass.active ? "transparent" : ThemeBackend.base
        }
        Rectangle {
            visible: hostContainer.outerCornerProgress > 0.001 && hostWin.dockPosition === "top" && hostWin.outerCornerRadius > 0.5 && (!hostWin.sameSideAsBar || hostContainer.height >= hostWin.outerCornerRadius)
            opacity: hostContainer.outerCornerProgress * (hostWin.sameSideAsBar ? hostContainer.revealProgress : 1.0)
            x: parent.width - hostWin.outerCornerRadius; y: 0
            width: hostWin.outerCornerRadius; height: hostWin.outerCornerRadius
            color: dockGlass.active ? "transparent" : ThemeBackend.base
        }
        Rectangle {
            visible: hostContainer.outerCornerProgress > 0.001 && hostWin.dockPosition === "left" && hostWin.outerCornerRadius > 0.5 && (!hostWin.sameSideAsBar || hostContainer.width >= hostWin.outerCornerRadius)
            opacity: hostContainer.outerCornerProgress * (hostWin.sameSideAsBar ? hostContainer.revealProgress : 1.0)
            x: 0; y: 0
            width: hostWin.outerCornerRadius; height: hostWin.outerCornerRadius
            color: dockGlass.active ? "transparent" : ThemeBackend.base
        }
        Rectangle {
            visible: hostContainer.outerCornerProgress > 0.001 && hostWin.dockPosition === "left" && hostWin.outerCornerRadius > 0.5 && (!hostWin.sameSideAsBar || hostContainer.width >= hostWin.outerCornerRadius)
            opacity: hostContainer.outerCornerProgress * (hostWin.sameSideAsBar ? hostContainer.revealProgress : 1.0)
            x: 0; y: parent.height - hostWin.outerCornerRadius
            width: hostWin.outerCornerRadius; height: hostWin.outerCornerRadius
            color: dockGlass.active ? "transparent" : ThemeBackend.base
        }
        Rectangle {
            visible: hostContainer.outerCornerProgress > 0.001 && hostWin.dockPosition === "right" && hostWin.outerCornerRadius > 0.5 && (!hostWin.sameSideAsBar || hostContainer.width >= hostWin.outerCornerRadius)
            opacity: hostContainer.outerCornerProgress * (hostWin.sameSideAsBar ? hostContainer.revealProgress : 1.0)
            x: parent.width - hostWin.outerCornerRadius; y: 0
            width: hostWin.outerCornerRadius; height: hostWin.outerCornerRadius
            color: dockGlass.active ? "transparent" : ThemeBackend.base
        }
        Rectangle {
            visible: hostContainer.outerCornerProgress > 0.001 && hostWin.dockPosition === "right" && hostWin.outerCornerRadius > 0.5 && (!hostWin.sameSideAsBar || hostContainer.width >= hostWin.outerCornerRadius)
            opacity: hostContainer.outerCornerProgress * (hostWin.sameSideAsBar ? hostContainer.revealProgress : 1.0)
            x: parent.width - hostWin.outerCornerRadius; y: parent.height - hostWin.outerCornerRadius
            width: hostWin.outerCornerRadius; height: hostWin.outerCornerRadius
            color: dockGlass.active ? "transparent" : ThemeBackend.base
        }
    }

    GlassFillets {
        card: dockBg
        surfaceEnabled: hostContainer.outerCornerProgress > 0.001 && (!hostWin.sameSideAsBar || (hostWin.isVertical ? hostContainer.width : hostContainer.height) >= hostWin.outerCornerRadius)
        filletRadius: hostWin.outerCornerRadius
        filletDir: Qt.vector2d(hostWin.dockPosition === "left" ? -1 : (hostWin.dockPosition === "right" ? 1 : 0), hostWin.dockPosition === "top" ? -1 : (hostWin.dockPosition === "bottom" ? 1 : 0))
        opacity: hostContainer.outerCornerProgress * (hostWin.sameSideAsBar ? hostContainer.revealProgress : 1)
    }

    ShaderEffect {
        visible: !dockGlass.active && hostContainer.outerCornerProgress > 0.001 && hostWin.outerCornerRadius > 0.5 && (!hostWin.sameSideAsBar || (hostWin.isVertical ? hostContainer.width : hostContainer.height) >= hostWin.outerCornerRadius)
        opacity: hostContainer.outerCornerProgress * (hostWin.sameSideAsBar ? hostContainer.revealProgress : 1.0)
        x: {
            if (hostWin.dockPosition === "left") return 0;
            if (hostWin.dockPosition === "right") return parent.width - hostWin.outerCornerRadius;
            return -hostWin.outerCornerRadius;
        }
        y: {
            if (hostWin.dockPosition === "bottom") return parent.height - hostWin.outerCornerRadius;
            if (hostWin.dockPosition === "left" || hostWin.dockPosition === "right") return -hostWin.outerCornerRadius;
            return 0;
        }
        width: hostWin.outerCornerRadius
        height: hostWin.outerCornerRadius
        property vector2d itemSize: Qt.vector2d(width, height)
        property real cornerIndex: {
            if (hostWin.dockPosition === "bottom") return 3.0;
            if (hostWin.dockPosition === "left") return 2.0;
            if (hostWin.dockPosition === "right") return 3.0;
            return 1.0;
        }
        property color color: ThemeBackend.base
        fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/ui/corner_cutout.frag.qsb"
    }

    ShaderEffect {
        visible: !dockGlass.active && hostContainer.outerCornerProgress > 0.001 && hostWin.outerCornerRadius > 0.5 && (!hostWin.sameSideAsBar || (hostWin.isVertical ? hostContainer.width : hostContainer.height) >= hostWin.outerCornerRadius)
        opacity: hostContainer.outerCornerProgress * (hostWin.sameSideAsBar ? hostContainer.revealProgress : 1.0)
        x: {
            if (hostWin.dockPosition === "left") return 0;
            if (hostWin.dockPosition === "right") return parent.width - hostWin.outerCornerRadius;
            return parent.width;
        }
        y: {
            if (hostWin.dockPosition === "bottom") return parent.height - hostWin.outerCornerRadius;
            if (hostWin.dockPosition === "left" || hostWin.dockPosition === "right") return parent.height;
            return 0;
        }
        width: hostWin.outerCornerRadius
        height: hostWin.outerCornerRadius
        property vector2d itemSize: Qt.vector2d(width, height)
        property real cornerIndex: {
            if (hostWin.dockPosition === "bottom") return 2.0;
            if (hostWin.dockPosition === "left") return 0.0;
            if (hostWin.dockPosition === "right") return 1.0;
            return 0.0;
        }
        property color color: ThemeBackend.base
        fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/ui/corner_cutout.frag.qsb"
    }
}
