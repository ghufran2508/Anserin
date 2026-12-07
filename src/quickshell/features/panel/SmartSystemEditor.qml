import QtQuick
import "../../"

// Edit module's vertical style editor card for the Smart System Monitor style (panel.smartSystem.tone: "mirror" | "theme").
StyleEditorCard {
    id: card
    icon: "󰍛"
    title: "Smart system"
    subtitle: "System monitor style"

    readonly property string tone: Config.getSetting("panel.smartSystem.tone", "mirror") === "theme" ? "theme" : "mirror"

    StyleEditorGroup {
        title: "Appearance"
        badge: "Saved"

        StyleEditorChoices {
            label: "Surface tone"
            current: card.tone
            options: [{ id: "mirror", name: "Mirror White" }, { id: "theme", name: "Theme Tint" }]
            onChosen: (id) => Config.setSetting("panel.smartSystem.tone", id)
        }
    }
}
