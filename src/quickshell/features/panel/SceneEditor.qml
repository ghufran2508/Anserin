import QtQuick
import "../../"

// Edit module's vertical style editor card for the Dashboard Weather scene, sitting in the left column beside the
// large live preview. Adjust saves panel.weatherScene.* at once; Test overrides time, date, weather and wind on
// the big preview only (`test` is null outside Test).
StyleEditorCard {
    id: card
    icon: "󰖐"
    title: "Weather scene"
    subtitle: "Dashboard backdrop"

    property string mode: "adjust"            // adjust, test

    // ---------- saved settings ----------
    readonly property var settings: Config.getSetting("panel.weatherScene", {}) || {}
    readonly property string look: settings.look || "flat"
    readonly property string moon: settings.moon || "yellow"
    readonly property real strength: settings.strength !== undefined ? settings.strength : 1
    readonly property bool arcOn: settings.path === true
    readonly property string arcTone: settings.pathTone || "theme"
    function save(key, value) { Config.setSetting("panel.weatherScene." + key, value); }

    // ---------- test values ----------
    property var live: null
    onModeChanged: {
        if (mode !== "test" || !live) return;
        testHour = live.hour;
        testDay = live.dayOffset;
        testWeather = live.condition;
        testWind = live.wind;
    }
    property real testHour: new Date().getHours() + new Date().getMinutes() / 60
    property int testDay: 0
    property string testWeather: "clear"
    property real testWind: 3
    readonly property var test: mode === "test" ? { hour: testHour, dayOffset: testDay, condition: testWeather, wind: testWind } : null

    function clock(h) {
        const m = Math.floor(h * 60 + 0.0001);
        return String(Math.floor(m / 60) % 24).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0");
    }

    // ---------- Mode switcher ----------
    StyleEditorChoices {
        current: card.mode
        options: [{ id: "adjust", name: "Adjust" }, { id: "test", name: "Test preview" }]
        onChosen: (id) => card.mode = id
    }

    // ---------- Adjust ----------
    StyleEditorGroup {
        visible: card.mode === "adjust"
        title: "Look & Moon"
        badge: "Saved"

        StyleEditorChoices {
            label: "Look"
            current: card.look
            options: [{ id: "flat", name: "Flat" }, { id: "pixel", name: "Pixel" }, { id: "soft", name: "Soft" }]
            onChosen: (id) => card.save("look", id)
        }

        StyleEditorChoices {
            label: "Moon"
            current: card.moon
            options: [{ id: "yellow", name: "Yellow" }, { id: "white", name: "White" }]
            onChosen: (id) => card.save("moon", id)
        }

        StyleEditorSlider {
            label: "Strength"
            from: 0.2; to: 1; stepSize: 0.05
            value: card.strength
            valueText: Math.round(value * 100) + "%"
            onMoved: (v) => card.save("strength", Math.round(v * 100) / 100)
        }
    }

    StyleEditorGroup {
        visible: card.mode === "adjust"
        title: "Sun & Moon Path"
        badge: "Saved"

        StyleEditorChoices {
            label: "Arc line"
            current: card.arcOn ? "on" : "off"
            options: [{ id: "off", name: "Off" }, { id: "on", name: "On" }]
            onChosen: (id) => card.save("path", id === "on")
        }

        StyleEditorChoices {
            label: "Arc colour"
            enabledRow: card.arcOn
            current: card.arcTone
            options: [{ id: "theme", name: "Theme" }, { id: "daynight", name: "Day & night" }]
            onChosen: (id) => card.save("pathTone", id)
        }
    }

    // ---------- Test (preview only) ----------
    StyleEditorGroup {
        visible: card.mode === "test"
        title: "Time & Moon Phase"
        badge: "Preview"

        StyleEditorSlider {
            label: "Time"
            from: 0; to: 23 + 59 / 60; stepSize: 1 / 60
            value: card.testHour
            valueText: card.clock(value)
            onMoved: (v) => card.testHour = v
        }

        StyleEditorSlider {
            label: "Date (moon)"
            from: 0; to: 29; stepSize: 1
            value: card.testDay
            valueText: {
                const d = new Date();
                d.setDate(d.getDate() + card.testDay);
                return d.toLocaleDateString(Qt.locale(I18n.currentLang), "d MMM");
            }
            onMoved: (v) => card.testDay = Math.round(v)
        }
    }

    StyleEditorGroup {
        visible: card.mode === "test"
        title: "Weather & Wind"
        badge: "Preview"

        StyleEditorChoices {
            label: "Condition"
            columns: 4
            current: card.testWeather
            options: [{ id: "clear", name: "Clear" }, { id: "cloudy", name: "Cloudy" }, { id: "overcast", name: "Overcast" },
                      { id: "mist", name: "Mist" }, { id: "rain", name: "Rain" }, { id: "snow", name: "Snow" }, { id: "storm", name: "Storm" }]
            onChosen: (id) => card.testWeather = id
        }

        StyleEditorSlider {
            label: "Wind"
            from: 0; to: 30; stepSize: 1
            value: card.testWind
            valueText: Math.round(value) + " m/s"
            onMoved: (v) => card.testWind = v
        }
    }
}
