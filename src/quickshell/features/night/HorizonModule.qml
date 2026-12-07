import QtQuick
import Quickshell.Widgets
import "../../"
import "."

// Horizon as a style of one module (Edit module: User, Weather): its page on a piece of the night, in any panel.
ClippingRectangle {
    id: root
    property string module: "user"
    property bool active: false
    radius: ThemeBackend.clampedBorderRadius
    color: Night.ink
    NightSky { anchors.fill: parent; seed: root.module === "user" ? 2.3 : 5.1; running: root.active && root.visible; calm: true }
    Loader {
        id: page
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -root.height * 0.04
        width: 428
        scale: item ? Math.min(1.2, (root.width - 56) / 428, (root.height - 104) / Math.max(1, item.implicitHeight)) : 1
        sourceComponent: root.module === "user" ? user : weather
    }
    Component { id: user; HorizonUser { width: 428; active: root.active } }
    Component { id: weather; HorizonWeather { width: 428; active: root.active } }
}
