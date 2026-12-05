import QtQuick
import "../../ui/expressive"
import "../../"
import "."

// One bubble of the desktop's radial menu, with its motion. When the menu opens (`openSerial` changes) it waits
// `slotIndex * stagger` ms, then shoots out of the hub, past its place once (~25%) and back, turning 90° clockwise.
// It folds back in with the menu (`shown`) or after a pick (`fold`); the picked one (`flight` 0..1) shoots into the
// hub instead, stretched along its path like a drop.
RadialBubble {
    id: slot
    property int slotIndex: 0
    property int count: 4
    property real ringRadius: 80
    property real centerX: 0
    property real centerY: 0
    property real shown: 1
    property real fold: 0
    property real flight: 0
    property bool picked: false
    property int openSerial: 0
    property int stagger: 70

    property real grow: 0
    readonly property real enter: Math.max(0, grow) * shown
    readonly property real angle: -90 + slotIndex * 360 / count - (1 - Math.min(1, enter)) * 90   // degrees, clockwise
    readonly property real radius: ringRadius * enter * (picked ? 1 - flight : 1 - fold)
    // stretched along the path while it flies in, most in the middle of the flight
    readonly property real stretch: picked ? Math.sin(Math.PI * Math.min(1, flight)) * 0.5 : 0

    x: centerX + Math.cos(angle * Math.PI / 180) * radius - width / 2
    y: centerY + Math.sin(angle * Math.PI / 180) * radius - height / 2
    scale: (0.35 + 0.65 * enter) * (picked ? 1 : 1 - 0.5 * fold)
    opacity: Math.min(1, enter * 1.4) * (picked ? (flight < 0.8 ? 1 : (1 - flight) / 0.2) : 1 - fold)
    transform: [
        Rotation { origin.x: slot.width / 2; origin.y: slot.height / 2; angle: -slot.angle },
        Scale { origin.x: slot.width / 2; origin.y: slot.height / 2; xScale: 1 + slot.stretch; yScale: 1 - slot.stretch * 0.45 },
        Rotation { origin.x: slot.width / 2; origin.y: slot.height / 2; angle: slot.angle }
    ]

    // one bounce: OutBack with overshoot 3 peaks at 1.25 and comes back without wobbling
    NumberAnimation { id: growAnim; target: slot; property: "grow"; from: 0; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 3 }
    Timer { id: launch; interval: slot.slotIndex * slot.stagger; onTriggered: growAnim.restart() }
    onOpenSerialChanged: {
        growAnim.stop();
        grow = 0;
        launch.restart();
    }
}
