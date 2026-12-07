import QtQuick
import "../../../"
import ".."
import "../../media" as Media
import "../../night" as NightLooks

// Lazy-loaded host for BlankPanel's Music page so BlankPanel.qml does not eagerly compile media/* on first open.
Item {
    id: host
    property var panel: null
    property bool active: false

    function s(v) { return panel ? panel.s(v) : Scaler.s(v); }

    readonly property bool horizon: PanelLayout.style("music") === "horizon"

    Loader {
        anchors.centerIn: parent
        active: !host.horizon
        sourceComponent: Media.MusicPopup {
            readonly property real factor: 0.9
            width: host.s(625) * factor
            height: host.s(565) * factor
            sizeFactor: factor
            playIntro: false
            visible: host.active
        }
    }
    Loader {
        anchors.fill: parent
        active: host.horizon
        sourceComponent: NightLooks.HorizonModule { module: "music"; active: host.active }
    }
}
