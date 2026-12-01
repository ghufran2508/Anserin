import QtQuick
import "../../../"
import ".."
import "../smartweather" as SmartWeather

// Lazy-loaded host for BlankPanel's Weather page (Classic / Dashboard / Smart / Minimal).
Item {
    id: host
    property var panel: null
    property bool active: false

    readonly property string style: PanelLayout.style("weather")

    Loader {
        anchors.fill: parent
        active: host.style !== "smart" && host.style !== "minimal"
        visible: active
        asynchronous: true
        source: active ? Qt.resolvedUrl("../WeatherPage.qml") : ""
        onLoaded: {
            if (!item) return;
            item.active = Qt.binding(() => host.active && host.style !== "smart" && host.style !== "minimal");
            item.dashboard = Qt.binding(() => host.style === "dashboard");
        }
    }

    // Smart: drawn at its design size (565 x 525) and scaled to the page
    Loader {
        active: host.style === "smart"
        width: 565
        height: 525
        scale: host.width / 565
        transformOrigin: Item.TopLeft
        sourceComponent: SmartWeather.SmartWeatherPage {
            running: host.active
            liveTime: true
            cornerRadius: Math.min(ThemeBackend.borderRadius, 20) / Math.max(0.01, host.width / 565)
            showArc: Config.getSetting("panel.smartWeather.arc", true) !== false
        }
    }

    // Minimal: 2-page Expressive Weather + Calendar hub (Continuous 24h Mountain Sky + Clean Low-Orbit Earth)
    Loader {
        anchors.fill: parent
        active: host.style === "minimal"
        visible: active
        sourceComponent: SmartWeather.MinimalWeatherPage {
            running: host.active
            cornerRadius: Math.min(ThemeBackend.clampedBorderRadius, 22)
            onTypingChanged: if (host.panel) host.panel.pageTyping = typing
            Component.onDestruction: if (host.panel) host.panel.pageTyping = false
        }
    }
}
