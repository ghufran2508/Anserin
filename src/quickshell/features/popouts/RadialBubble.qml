import QtQuick
import QtQuick.Shapes
import "../../ui/expressive"
import "../../"

// One glass bubble of the desktop's radial menu. The frosted wallpaper behind it is drawn once for all
// bubbles by DesktopMenu (a single blur cut to the bubble circles); this draws the tint, gloss, rim and icon.
// Grows a little on hover; `glass` false (Liquid glass off) gives it a see-through theme tint instead.
Item {
    id: bubble
    property string icon: ""
    property string iconPath: ""        // 24x24 SVG path for logos no font has (Claude)
    property bool glass: true
    property bool interactive: true
    readonly property bool hovered: ma.containsMouse && interactive
    readonly property real growth: hoverSpring.value   // the hover/press scale, for the blur mask to follow
    signal activated()

    ExSpring { id: hoverSpring; token: "spatialFast"; eps: 0.0005; target: ma.pressed && bubble.interactive ? 0.94 : (bubble.hovered ? 1.12 : 1) }

    Item {
        id: body
        anchors.fill: parent
        scale: hoverSpring.value

        // tint: theme base on top, the accent glowing up from below
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.alpha(ThemeBackend.base, bubble.glass ? 0.3 : 0.46) }
                GradientStop { position: 1.0; color: Qt.alpha(Qt.tint(ThemeBackend.base, Qt.alpha(ThemeBackend.mauve, 0.5)), (bubble.glass ? 0.42 : 0.6) + (bubble.hovered ? 0.18 : 0)) }
            }
            border.width: 1
            border.color: Qt.alpha(bubble.hovered ? ThemeBackend.mauve : ThemeBackend.onScrim, bubble.hovered ? 0.85 : 0.4)
            Behavior on border.color { ColorAnimation { duration: ExMotion.fast } }
        }

        // a thin band of light along the top, like on a soap bubble
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.06
            width: parent.width * 0.5; height: parent.height * 0.18
            radius: height / 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.alpha("#ffffff", 0.16) }
                GradientStop { position: 1.0; color: Qt.alpha("#ffffff", 0) }
            }
        }

        Text {
            visible: bubble.iconPath === ""
            anchors.centerIn: parent
            text: bubble.icon
            font.family: ThemeBackend.iconFont
            font.pixelSize: Math.round(parent.width * 0.38)
            color: bubble.hovered ? ThemeBackend.mauve : ThemeBackend.text
            Behavior on color { ColorAnimation { duration: ExMotion.fast } }
        }

        Shape {
            visible: bubble.iconPath !== ""
            anchors.centerIn: parent
            width: 24; height: 24
            scale: parent.width * 0.36 / 24
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillColor: bubble.hovered ? ThemeBackend.mauve : ThemeBackend.text
                PathSvg { path: bubble.iconPath }
            }
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: bubble.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: bubble.activated()
    }
}
