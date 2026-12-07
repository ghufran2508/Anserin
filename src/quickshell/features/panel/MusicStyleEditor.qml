import QtQuick
import "../../"

// Edit module's vertical style editor card for one Music style (Classic, Split, Smart or Minimal), sitting in the
// left column beside the large live preview. Everything is saved immediately into panel.music via PanelLayout.setMusic.
StyleEditorCard {
    id: card
    icon: "󰎈"
    title: "Music · " + styleName
    subtitle: "Style & playback layout"

    property string styleId: "original"    // original, m3, m5, minimal

    Component.onCompleted: AudioProcessor.initialize()

    readonly property var music: PanelLayout.music
    readonly property string styleName: ({ original: "Classic", m3: "Split", m5: "Smart", minimal: "Minimal" })[styleId] || "Classic"
    readonly property string cover: {
        const v = music[styleId + "Cover"];
        return ["original", "record", "image"].indexOf(v) >= 0 ? v : (styleId === "m3" ? "image" : "original");
    }

    // ---------- Style-specific visuals ----------
    StyleEditorGroup {
        title: "Visuals"
        badge: "Saved"

        // Smart (m5): tone & background
        StyleEditorChoices {
            visible: card.styleId === "m5"
            label: "Surface tone"
            current: card.music.m5Tone === "theme" ? "theme" : "mirror"
            options: [{ id: "mirror", name: "Mirror White" }, { id: "theme", name: "Theme Tint" }]
            onChosen: (id) => PanelLayout.setMusic("m5Tone", id)
        }
        StyleEditorChoices {
            visible: card.styleId === "m5"
            label: "Background"
            current: card.music.m5Background === "plain" ? "plain" : "orbs"
            options: [{ id: "orbs", name: "Orbs" }, { id: "plain", name: "Plain" }]
            onChosen: (id) => PanelLayout.setMusic("m5Background", id)
        }

        // Minimal: background, spectrum bars and light wave
        StyleEditorChoices {
            visible: card.styleId === "minimal"
            label: "Background"
            current: card.music.minimalBackground === "plain" ? "plain" : "orbs"
            options: [{ id: "orbs", name: "Orbs" }, { id: "plain", name: "Plain" }]
            onChosen: (id) => PanelLayout.setMusic("minimalBackground", id)
        }
        StyleEditorChoices {
            visible: card.styleId === "minimal"
            label: "Visualizer"
            current: card.music.minimalBars === false ? "off" : "on"
            options: [{ id: "off", name: "Off" }, { id: "on", name: "On" }]
            onChosen: (id) => PanelLayout.setMusic("minimalBars", id === "on")
        }
        StyleEditorChoices {
            visible: card.styleId === "minimal"
            label: "Wave"
            current: card.music.minimalWave === false ? "off" : "on"
            options: [{ id: "off", name: "Off" }, { id: "on", name: "On" }]
            onChosen: (id) => PanelLayout.setMusic("minimalWave", id === "on")
        }

        // Classic & Split: cover, background (Split), visualizer
        StyleEditorChoices {
            visible: card.styleId === "original" || card.styleId === "m3"
            label: "Cover"
            current: card.cover
            options: [{ id: "original", name: "Disc" }, { id: "record", name: "Vinyl" }, { id: "image", name: "Image" }]
            onChosen: (id) => PanelLayout.setMusic(card.styleId + "Cover", id)
        }
        StyleEditorChoices {
            visible: card.styleId === "m3"
            label: "Background"
            current: card.music.m3Background === "original" ? "original" : "m3"
            options: [{ id: "m3", name: "Panels" }, { id: "original", name: "Plain" }]
            onChosen: (id) => PanelLayout.setMusic("m3Background", id)
        }
        StyleEditorChoices {
            visible: card.styleId === "original" || card.styleId === "m3"
            label: "Visualizer"
            current: card.music.cavaEnabled === true ? "on" : "off"
            options: [{ id: "off", name: "Off" }, { id: "on", name: "On" }]
            onChosen: (id) => PanelLayout.setMusic("cavaEnabled", id === "on")
        }
    }

    // ---------- Sound & Layout ----------
    StyleEditorGroup {
        title: "Sound & Layout"
        badge: "Saved"

        StyleEditorChoices {
            label: "Dynamic EQ"
            enabledRow: AudioProcessor.ready
            current: AudioProcessor.dynamicEq ? "on" : "off"
            options: [{ id: "off", name: "Off" }, { id: "on", name: "On" }]
            onChosen: (id) => PanelLayout.setMusic("dynamicEq", id === "on")
        }

        StyleEditorChoices {
            label: "Opens on"
            current: PanelLayout.firstPage(card.styleId)
            options: [{ id: "lyrics", name: "Lyrics" }, { id: "eq", name: "Equalizer" }]
            onChosen: (id) => PanelLayout.setMusic(card.styleId + "FirstPage", id)
        }

        StyleEditorChoices {
            label: "Lyrics style"
            current: ["code", "words"].indexOf(card.music[card.styleId + "Lyrics"]) >= 0 ? card.music[card.styleId + "Lyrics"] : "classic"
            options: [{ id: "classic", name: "Classic" }, { id: "code", name: "Code" }, { id: "words", name: "Words" }]
            onChosen: (id) => PanelLayout.setMusic(card.styleId + "Lyrics", id)
        }

        Text {
            visible: AudioProcessor.error !== ""
            width: parent.width
            text: AudioProcessor.error
            wrapMode: Text.WordWrap
            font.family: ThemeBackend.fontFamily
            font.pixelSize: Math.round(card.s(11))
            color: ThemeBackend.red
        }
    }
}
