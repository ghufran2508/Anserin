import QtQuick
import "../../"

Item {
    id: handlesRoot
    property var widgetProxyItem: null
    property var itemModel: null
    property var mode: null
    property var workspace: null
    property bool previewReady: false
    property bool isAspectLocked: false
    property bool isRotated90: false

    readonly property real unshrink: mode ? mode.unshrink : 1.0
    readonly property bool activeSelected: widgetProxyItem ? widgetProxyItem.isSelected : false

    function s(v) { return Scaler.s(v); }

    readonly property var handleSpecs: [
        { id: "tl", isCorner: true, left: true, top: true, right: false, bottom: false },
        { id: "tr", isCorner: true, left: false, top: true, right: true, bottom: false },
        { id: "bl", isCorner: true, left: true, top: false, right: false, bottom: true },
        { id: "br", isCorner: true, left: false, top: false, right: true, bottom: true },
        { id: "top", isCorner: false, left: false, top: true, right: false, bottom: false },
        { id: "bottom", isCorner: false, left: false, top: false, right: false, bottom: true },
        { id: "left", isCorner: false, left: true, top: false, right: false, bottom: false },
        { id: "right", isCorner: false, left: false, top: false, right: true, bottom: false }
    ]

    Repeater {
        model: handlesRoot.handleSpecs
        delegate: MouseArea {
            id: resizeMa
            z: 20
            readonly property var spec: modelData
            readonly property bool corner: spec.isCorner

            x: {
                if (corner) return spec.left ? -handlesRoot.s(6) * handlesRoot.unshrink : (handlesRoot.width - width + handlesRoot.s(6) * handlesRoot.unshrink);
                if (spec.left) return -handlesRoot.s(8);
                if (spec.right) return handlesRoot.width - width + handlesRoot.s(8);
                return handlesRoot.s(18);
            }
            y: {
                if (corner) return spec.top ? -handlesRoot.s(6) * handlesRoot.unshrink : (handlesRoot.height - height + handlesRoot.s(6) * handlesRoot.unshrink);
                if (spec.top) return -handlesRoot.s(8);
                if (spec.bottom) return handlesRoot.height - height + handlesRoot.s(8);
                return handlesRoot.s(18);
            }
            width: {
                if (corner) return handlesRoot.s(24) * handlesRoot.unshrink;
                if (spec.left || spec.right) return handlesRoot.s(16) * handlesRoot.unshrink;
                return Math.max(0, handlesRoot.width - handlesRoot.s(36));
            }
            height: {
                if (corner) return handlesRoot.s(24) * handlesRoot.unshrink;
                if (spec.top || spec.bottom) return handlesRoot.s(16) * handlesRoot.unshrink;
                return Math.max(0, handlesRoot.height - handlesRoot.s(36));
            }

            visible: corner || !handlesRoot.isAspectLocked
            enabled: visible && handlesRoot.previewReady && handlesRoot.activeSelected
            hoverEnabled: true
            preventStealing: true
            cursorShape: {
                if (spec.id === "tl" || spec.id === "br") return handlesRoot.isRotated90 ? Qt.SizeBDiagCursor : Qt.SizeFDiagCursor;
                if (spec.id === "tr" || spec.id === "bl") return handlesRoot.isRotated90 ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor;
                if (spec.top || spec.bottom) return handlesRoot.isRotated90 ? Qt.SizeHorCursor : Qt.SizeVerCursor;
                return handlesRoot.isRotated90 ? Qt.SizeVerCursor : Qt.SizeHorCursor;
            }

            property real startMouseX
            property real startMouseY
            property real startWidth
            property real startHeight
            property real startWidgetX
            property real startWidgetY

            // Tactile ws5 spring corner dot handle (visible on the 4 corners when selected)
            Rectangle {
                visible: resizeMa.corner && handlesRoot.activeSelected
                anchors.centerIn: parent
                width: handlesRoot.s(9) * handlesRoot.unshrink
                height: width
                radius: width * 0.5
                color: ThemeBackend.mauve
                border.width: Math.max(1.5, handlesRoot.s(1.6) * handlesRoot.unshrink)
                border.color: ThemeBackend.base
                scale: resizeMa.pressed ? 1.32 : (resizeMa.containsMouse ? 1.18 : 1.0)
                Behavior on scale { SpringAnimation { spring: 8.5; damping: 0.5 } }
            }

            onPressed: (mouse) => {
                if (!handlesRoot.widgetProxyItem || !handlesRoot.itemModel || !handlesRoot.workspace) return;
                handlesRoot.widgetProxyItem.bringToFront();
                let localPos = mapToItem(handlesRoot.workspace, mouse.x, mouse.y);
                startMouseX = localPos.x;
                startMouseY = localPos.y;
                startWidth = handlesRoot.itemModel.wWidth;
                startHeight = handlesRoot.itemModel.wHeight;
                startWidgetX = handlesRoot.itemModel.wX;
                startWidgetY = handlesRoot.itemModel.wY;
            }

            onPositionChanged: (mouse) => {
                if (pressed && handlesRoot.widgetProxyItem) {
                    handlesRoot.widgetProxyItem.applyResize(
                        mouse, startMouseX, startMouseY, startWidth, startHeight, startWidgetX, startWidgetY,
                        resizeMa, { left: spec.left, top: spec.top, right: spec.right, bottom: spec.bottom }, corner
                    );
                }
            }

            onReleased: { if (handlesRoot.widgetProxyItem) handlesRoot.widgetProxyItem.finalizeSync(); }
            onCanceled: { if (handlesRoot.widgetProxyItem) handlesRoot.widgetProxyItem.finalizeSync(); }
        }
    }
}
