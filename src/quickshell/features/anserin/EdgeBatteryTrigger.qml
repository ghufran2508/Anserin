import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../"

// Anserin interface fallback: standalone edge hover PanelWindow ONLY when ScreenEdges.modern is disabled
// (when ScreenEdges.modern is true, ScreenBorder hosts both left & right edge triggers with zero extra GL contexts).
Variants {
    id: root
    property string edge: "right"
    // Skip the screen whose edge triggers are already hosted by Main.qml (avoids extra GL contexts)
    property var skipScreen: null
    signal triggered(string screenName)
    // the pointer touched the strip: fires 150 ms before triggered, used to prewarm the panel
    signal approached(string screenName)
    model: ScreenEdges.modern ? [] : Quickshell.screens.filter(s => s !== root.skipScreen)

    PanelWindow {
        required property var modelData
        screen: modelData
        WlrLayershell.namespace: root.edge === "right" ? "anserin-edge-battery" : "anserin-edge-" + root.edge
        WlrLayershell.layer: WlrLayer.Top
        exclusionMode: ExclusionMode.Ignore
        anchors.right: root.edge === "right"
        anchors.left: root.edge === "left"
        implicitWidth: 2
        implicitHeight: Math.max(160, Math.round(modelData.height * 0.3))
        color: "transparent"

        HoverHandler {
            id: hover
            onHoveredChanged: if (hovered) root.approached(modelData.name)
        }
        Timer {
            interval: 150
            running: hover.hovered
            onTriggered: root.triggered(modelData.name)
        }
    }
}
