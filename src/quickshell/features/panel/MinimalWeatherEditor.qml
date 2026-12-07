import QtQuick
import "../../"

// Edit module's vertical style editor card for Minimal Weather, sitting in the left column beside the large live
// preview. Only the Sun & Moon arc is saved (panel.minimalWeather.arc); view, time, weather and wind drive the
// preview only.
StyleEditorCard {
    id: card
    icon: "󰖐"
    title: "Minimal weather"
    subtitle: "Style & live sky preview"

    property bool open: false               // Cycle runs only while open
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

    readonly property string timePreset: card.cycling ? "cycle"
        : card.liveTime ? "live"
        : Math.abs(card.testHour - 6.2) < 0.3 ? "dawn"
        : Math.abs(card.testHour - 12.5) < 0.3 ? "noon"
        : Math.abs(card.testHour - 17.75) < 0.3 ? "sunset"
        : (card.testHour >= 22.5 || card.testHour <= 1) ? "night" : ""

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

    // ---------- Saved style settings ----------
    StyleEditorGroup {
        title: "Style settings"
        badge: "Saved"

        StyleEditorChoices {
            label: "Sun & Moon arc"
            current: card.arcOn ? "on" : "off"
            options: [{ id: "off", name: "Off" }, { id: "on", name: "On" }]
            onChosen: (id) => Config.setSetting("panel.minimalWeather.arc", id === "on")
        }
    }

    // ---------- Preview view ----------
    StyleEditorGroup {
        title: "Preview view"
        badge: "Preview"

        StyleEditorChoices {
            label: "Scene"
            current: card.space ? "space" : "ground"
            options: [{ id: "ground", name: "Ground" }, { id: "space", name: "Space" }]
            onChosen: (id) => card.space = id === "space"
        }

        StyleEditorChoices {
            label: "Lower panel"
            current: card.atmosphere ? "atmosphere" : "calendar"
            options: [{ id: "calendar", name: "Calendar" }, { id: "atmosphere", name: "Atmosphere" }]
            onChosen: (id) => { card.atmosphere = id === "atmosphere"; card.space = false; }
        }
    }

    // ---------- Preview time ----------
    StyleEditorGroup {
        title: "Preview time"
        badge: "Preview"

        StyleEditorChoices {
            columns: 3
            current: card.timePreset
            options: [
                { id: "dawn", name: "Dawn" },
                { id: "noon", name: "Noon" },
                { id: "sunset", name: "Sunset" },
                { id: "night", name: "Night" },
                { id: "live", name: "Live" },
                { id: "cycle", name: card.cycling ? "❚❚ Cycle" : "▶ Cycle" }
            ]
            onChosen: (id) => {
                if (id === "dawn") card.setHour(6.2);
                else if (id === "noon") card.setHour(12.5);
                else if (id === "sunset") card.setHour(17.75);
                else if (id === "night") card.setHour(23.25);
                else if (id === "live") { card.liveTime = true; card.cycling = false; }
                else if (id === "cycle") {
                    if (card.liveTime) card.testHour = card.shownHour;
                    card.liveTime = false;
                    card.cycling = !card.cycling;
                }
            }
        }

        StyleEditorSlider {
            label: "Time of day"
            from: 0; to: 23.98; stepSize: 1 / 60
            value: card.shownHour
            valueText: card.clock(card.shownHour)
            onMoved: (v) => card.setHour(v)
        }
    }

    // ---------- Preview sky ----------
    StyleEditorGroup {
        title: "Preview sky"
        badge: "Preview"

        StyleEditorChoices {
            label: "Condition"
            columns: 4
            current: card.condition
            options: [{ id: "", name: "Real" }, { id: "clear", name: "Clear" }, { id: "cloudy", name: "Cloudy" },
                      { id: "overcast", name: "Overcast" }, { id: "mist", name: "Mist" }, { id: "rain", name: "Rain" },
                      { id: "snow", name: "Snow" }, { id: "storm", name: "Storm" }]
            onChosen: (id) => { card.conditionPicked(); card.condition = id; card.space = false; }
        }

        StyleEditorSlider {
            label: "Wind"
            from: 0; to: 20; stepSize: 0.5
            value: Math.max(0, card.wind)
            valueText: card.wind < 0 ? "Real" : Math.round(card.wind) + " m/s"
            resetLabel: "Real"
            resetActive: card.wind < 0
            onMoved: (v) => card.wind = v
            onResetClicked: card.wind = -1
        }
    }
}
