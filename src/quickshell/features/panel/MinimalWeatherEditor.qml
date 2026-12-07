import QtQuick
import "../../"
import "../../ui"

// Edit module's bar for the Minimal Weather style, above the big preview. Its first row sets the preview's time
// (Dawn, Noon, Sunset, Night, Live, a 24-hour Cycle, or the slider); its second row which scene the preview shows
// (Ground or Space) and what lies under the sky (Calendar or Atmosphere); its third row a test weather for the sky
// (Real = the real weather), a test wind, and the Sun and Moon's arc across the sky. Everything except the arc is
// for the preview only and is not saved; the arc is saved (panel.minimalWeather.arc). The big preview reads `hour`
// (< 0 = live), `space`, `atmosphere`, `condition` and `wind` (< 0 = real).
SmartBar {
    id: card
    signal finished()

    property bool open: false               // the editor is out: Cycle runs only then
    property bool liveTime: true
    property bool cycling: false
    property real testHour: new Date().getHours() + new Date().getMinutes() / 60
    readonly property real hour: liveTime ? -1 : testHour
    readonly property real shownHour: liveTime ? DateTime.now.getHours() + DateTime.now.getMinutes() / 60 : testHour
    property bool space: false
    property bool atmosphere: false
    property string condition: ""           // "" = the weather now
    property real wind: -1                  // < 0 = the wind now
    readonly property bool arcOn: Config.getSetting("panel.minimalWeather.arc", true) !== false
    signal conditionPicked()

    function reset() {
        liveTime = true;
        cycling = false;
        space = false;
        atmosphere = false;
        condition = "";
        wind = -1;
    }
    function setHour(h) {
        liveTime = false;
        cycling = false;
        testHour = ((h % 24) + 24) % 24;
    }
    function clock(h) {
        const v = ((h % 24) + 24) % 24;
        const m = Math.floor(v * 60 + 0.0001);
        return String(Math.floor(m / 60) % 24).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0");
    }

    // a whole day and night in 22 seconds
    FrameAnimation {
        running: card.cycling && card.open
        onTriggered: card.testHour = (card.testHour + Math.min(frameTime, 0.05) * (24 / 22)) % 24
    }

    // ---------- the time ----------
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: card.s(6)
        SmartLabel { strong: true; text: "Minimal weather"; rightPadding: card.s(4) }
        SmartDivider {}
        SmartPill { label: "Dawn"; active: !card.liveTime && !card.cycling && Math.abs(card.testHour - 6.2) < 0.3; onClicked: card.setHour(6.2) }
        SmartPill { label: "Noon"; active: !card.liveTime && !card.cycling && Math.abs(card.testHour - 12.5) < 0.3; onClicked: card.setHour(12.5) }
        SmartPill { label: "Sunset"; active: !card.liveTime && !card.cycling && Math.abs(card.testHour - 17.75) < 0.3; onClicked: card.setHour(17.75) }
        SmartPill { label: "Night"; active: !card.liveTime && !card.cycling && (card.testHour >= 22.5 || card.testHour <= 1); onClicked: card.setHour(23.25) }
        SmartPill { label: "Live"; active: card.liveTime; onClicked: { card.liveTime = true; card.cycling = false; } }
        SmartPill {
            label: card.cycling ? "❚❚ Cycle" : "▶ Cycle"
            active: card.cycling
            onClicked: {
                if (card.liveTime) card.testHour = card.shownHour;
                card.liveTime = false;
                card.cycling = !card.cycling;
            }
        }
        SmartSlider {
            trackWidth: card.s(128)
            from: 0; to: 23.98; stepSize: 1 / 60
            value: card.shownHour
            valueText: card.clock(card.shownHour)
            onMoved: (v) => card.setHour(v)
        }
        SmartDivider {}
        SmartPill { label: I18n.t("widgets.redactor.done"); onClicked: card.finished() }
    }

    // ---------- the scene and what lies under the sky ----------
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: card.s(5)
        SmartChoices {
            current: card.space ? "space" : "ground"
            options: [{ id: "ground", name: "Ground" }, { id: "space", name: "Space" }]
            onChosen: (id) => card.space = id === "space"
        }
        SmartDivider {}
        SmartChoices {
            current: card.atmosphere ? "atmosphere" : "calendar"
            options: [{ id: "calendar", name: "Calendar" }, { id: "atmosphere", name: "Atmosphere" }]
            onChosen: (id) => { card.atmosphere = id === "atmosphere"; card.space = false; }
        }
    }

    // ---------- the weather, the wind and the arc ----------
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: card.s(5)
        SmartChoices {
            current: card.condition
            options: [{ id: "", name: "Real" }, { id: "clear", name: "Clear" }, { id: "cloudy", name: "Cloudy" },
                      { id: "overcast", name: "Overcast" }, { id: "mist", name: "Mist" }, { id: "rain", name: "Rain" },
                      { id: "snow", name: "Snow" }, { id: "storm", name: "Storm" }]
            onChosen: (id) => { card.conditionPicked(); card.condition = id; card.space = false; }
        }
        SmartDivider {}
        SmartSlider {
            label: "Wind"
            trackWidth: card.s(76)
            from: 0; to: 20; stepSize: 0.5
            value: Math.max(0, card.wind)
            valueText: card.wind < 0 ? "real" : Math.round(card.wind) + ""
            onMoved: (v) => card.wind = v
        }
        SmartPill { label: "Real"; active: card.wind < 0; onClicked: card.wind = -1 }
        SmartDivider {}
        SmartPill {
            label: card.arcOn ? "Arc On" : "Arc Off"
            active: card.arcOn
            onClicked: Config.setSetting("panel.minimalWeather.arc", !card.arcOn)
        }
    }
}
