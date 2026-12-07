import QtQuick
import "../../"

// Edit module's vertical style editor card for the Gargantua Network style, sitting in the left column beside the
// large live preview: black hole colour (Copper or Champagne), tilt (0° or 6.6°), and renderer (Unified or Classic).
// Each choice is saved immediately (panel.gargantua.colour, .tilt, .unified).
StyleEditorCard {
    id: card
    icon: "󰤨"
    title: "Gargantua"
    subtitle: "Network style"

    readonly property var look: Config.getSetting("panel.gargantua", {}) || {}
    function save(key, value) { Config.setSetting("panel.gargantua." + key, value); }

    StyleEditorGroup {
        title: "Black hole"
        badge: "Saved"

        StyleEditorChoices {
            label: "Colour"
            current: card.look.colour === "champagne" ? "champagne" : "copper"
            options: [{ id: "copper", name: "Copper" }, { id: "champagne", name: "Champagne" }]
            onChosen: (id) => card.save("colour", id)
        }

        StyleEditorChoices {
            label: "Tilt"
            current: card.look.tilt === true ? "on" : "off"
            options: [{ id: "off", name: "0°" }, { id: "on", name: "6.6°" }]
            onChosen: (id) => card.save("tilt", id === "on")
        }

        StyleEditorChoices {
            label: "Drawing"
            current: card.look.unified === false ? "classic" : "unified"
            options: [{ id: "unified", name: "Unified" }, { id: "classic", name: "Classic" }]
            onChosen: (id) => card.save("unified", id === "unified")
        }
    }
}
