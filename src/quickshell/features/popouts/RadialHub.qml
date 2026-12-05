import QtQuick
import QtQuick.Shapes
import "../../ui/expressive"
import "../../"

// The middle of the desktop's radial menu: a round button in the theme's accent colour.
// Shows a "+" that turns into "×" as the menu opens (`open` 0..1), the name of the bubble under the pointer
// (`label`), and the picked bubble's icon with a ripple once it lands (`pickedIcon`/`pickedIconPath`, `impact()`).
Item {
    id: hub
    property real open: 0
    property string label: ""
    property string pickedIcon: ""
    property string pickedIconPath: ""
    property bool picked: false
    signal closeRequested()

    readonly property color ink: ThemeBackend.crust
    property bool pending: false        // a bubble is on its way in: show nothing until it lands
    readonly property string mode: picked ? "picked" : (pending ? "" : (label !== "" ? "label" : "close"))

    ExSpring { id: pressSpring; token: "spatialFast"; eps: 0.0005; target: ma.pressed ? 0.93 : (ma.containsMouse && !hub.picked ? 1.05 : 1) }

    // a picked bubble landing: the button squashes along the bubble's path, then wobbles back like jelly
    property real squashAngle: 0
    ExSpring { id: squashSpring; token: "spatialJelly"; eps: 0.0005; target: 0 }
    function impact(angleDeg) {
        squashAngle = angleDeg;
        squashSpring.startFrom(-0.34);
    }
    function resetSquash() { squashSpring.snap(0); }
    transform: [
        Rotation { origin.x: hub.width / 2; origin.y: hub.height / 2; angle: -hub.squashAngle },
        Scale { origin.x: hub.width / 2; origin.y: hub.height / 2; xScale: 1 + squashSpring.value; yScale: 1 - squashSpring.value * 0.7 },
        Rotation { origin.x: hub.width / 2; origin.y: hub.height / 2; angle: hub.squashAngle }
    ]

    // ripple that leaves the button when a bubble is picked
    Rectangle {
        id: ripple
        anchors.centerIn: parent
        width: parent.width; height: width
        radius: width / 2
        color: "transparent"
        border.width: Scaler.s(2)
        border.color: ThemeBackend.mauve
        opacity: 0
        ParallelAnimation {
            id: rippleAnim
            NumberAnimation { target: ripple; property: "scale"; from: 1; to: 1.75; duration: 460; easing.type: Easing.OutCubic }
            NumberAnimation { target: ripple; property: "opacity"; from: 0.85; to: 0; duration: 460; easing.type: Easing.OutQuad }
        }
    }
    onPickedChanged: if (picked) rippleAnim.restart()

    Rectangle {
        id: face
        anchors.fill: parent
        radius: width / 2
        scale: pressSpring.value
        color: ThemeBackend.mauve
        border.width: 1
        border.color: Qt.alpha("#ffffff", 0.22)

        // "+" → "×": two bars turning 45° as the menu opens
        Item {
            id: cross
            anchors.centerIn: parent
            width: parent.width * 0.3; height: width
            rotation: 45 * hub.open
            opacity: hub.mode === "close" ? 1 : 0
            scale: hub.mode === "close" ? 1 : 0.6
            Behavior on opacity { NumberAnimation { duration: ExMotion.fast } }
            Behavior on scale { NumberAnimation { duration: ExMotion.normal; easing.type: Easing.OutBack } }
            Rectangle { anchors.centerIn: parent; width: parent.width; height: Scaler.s(2.5); radius: height / 2; color: hub.ink }
            Rectangle { anchors.centerIn: parent; width: Scaler.s(2.5); height: parent.height; radius: width / 2; color: hub.ink }
        }

        // the name of the bubble under the pointer
        Text {
            anchors.centerIn: parent
            width: parent.width * 0.8
            text: hub.label
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            lineHeight: 0.92
            font.family: ThemeBackend.fontFamily
            font.pixelSize: Math.round(Scaler.s(11))
            font.weight: Font.DemiBold
            color: hub.ink
            opacity: hub.mode === "label" ? 1 : 0
            scale: hub.mode === "label" ? 1 : 0.8
            Behavior on opacity { NumberAnimation { duration: ExMotion.fast } }
            Behavior on scale { NumberAnimation { duration: ExMotion.normal; easing.type: Easing.OutBack } }
        }

        // the picked bubble's icon, landing in the middle
        Item {
            anchors.fill: parent
            opacity: hub.mode === "picked" ? 1 : 0
            scale: hub.mode === "picked" ? 1 : 0.5
            Behavior on opacity { NumberAnimation { duration: ExMotion.fast } }
            Behavior on scale { NumberAnimation { duration: ExMotion.normal; easing.type: Easing.OutBack } }
            Text {
                visible: hub.pickedIconPath === ""
                anchors.centerIn: parent
                text: hub.pickedIcon
                font.family: ThemeBackend.iconFont
                font.pixelSize: Math.round(hub.width * 0.36)
                color: hub.ink
            }
            Shape {
                visible: hub.pickedIconPath !== ""
                anchors.centerIn: parent
                width: 24; height: 24
                scale: hub.width * 0.34 / 24
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"
                    fillColor: hub.ink
                    PathSvg { path: hub.pickedIconPath }
                }
            }
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: !hub.picked
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: hub.closeRequested()
    }
}
