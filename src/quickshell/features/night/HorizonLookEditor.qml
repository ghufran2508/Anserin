import QtQuick
import "../../"
import "../panel"
import "."

// Vertical customization card for the Horizon look inside Edit panel (LookEditor.qml):
// sits in the left column beside the live Horizon preview and saves immediately to panel.horizon.*.
StyleEditorCard {
    id: card
    icon: "󰖔"
    title: "Horizon look"
    subtitle: "Shades, border & starlight"

    // ---------- Multi-shade palette ----------
    StyleEditorGroup {
        title: "Multi-shade harmony"
        badge: "Saved"

        StyleEditorSlider {
            label: "Shade spread"
            from: 0; to: 1; stepSize: 0.02
            value: Night.horizon.spread
            valueText: Math.round(value * 100) + "%"
            onMoved: (v) => Night.setHorizon("spread", v)
        }

        // Live 5-shade preview strip derived from current Matugen accent
        Row {
            width: parent.width
            spacing: card.s(6)
            Repeater {
                model: [
                    { name: "Main", col: Night.shadeMain },
                    { name: "Cool", col: Night.shadeCool },
                    { name: "Mint", col: Night.shadeMint },
                    { name: "Warm", col: Night.shadeWarm },
                    { name: "Dusk", col: Night.shadeDusk }
                ]
                Rectangle {
                    required property var modelData
                    width: Math.floor((parent.width - card.s(24)) / 5)
                    height: card.s(36); radius: card.s(10)
                    color: Qt.alpha(modelData.col, 0.14)
                    border.width: 1; border.color: Qt.alpha(modelData.col, 0.35)
                    Column {
                        anchors.centerIn: parent; spacing: card.s(2)
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: card.s(10); height: width; radius: width / 2
                            color: modelData.col
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.name
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: Math.round(card.s(9.5))
                            color: ThemeBackend.subtext0
                        }
                    }
                }
            }
        }
    }

    // ---------- Panel border & corner stars ----------
    StyleEditorGroup {
        title: "Panel border"
        badge: "Saved"

        StyleEditorSlider {
            label: "Panel rim glow"
            from: 0; to: 1; stepSize: 0.02
            value: Night.horizon.rim
            valueText: Math.round(value * 100) + "%"
            onMoved: (v) => Night.setHorizon("rim", v)
        }

        StyleEditorSlider {
            label: "Border organic wave"
            from: 0; to: 1; stepSize: 0.02
            value: Night.horizon.wave
            valueText: Math.round(value * 100) + "%"
            onMoved: (v) => Night.setHorizon("wave", v)
        }

        StyleEditorSlider {
            label: "Corner stars (✦)"
            from: 0; to: 1; stepSize: 0.05
            value: Night.horizon.cornerStars
            valueText: Math.round(value * 100) + "%"
            onMoved: (v) => Night.setHorizon("cornerStars", v)
        }
    }

    // ---------- Tiles, sliders & headers ----------
    StyleEditorGroup {
        title: "Tiles & controls"
        badge: "Saved"

        StyleEditorSlider {
            label: "Tile tinted border"
            from: 0; to: 1; stepSize: 0.02
            value: Night.horizon.tileBorder
            valueText: Math.round(value * 100) + "%"
            onMoved: (v) => Night.setHorizon("tileBorder", v)
        }

        StyleEditorSlider {
            label: "Gradient star sliders"
            from: 0; to: 1; stepSize: 0.02
            value: Night.horizon.starSliders
            valueText: Math.round(value * 100) + "%"
            onMoved: (v) => Night.setHorizon("starSliders", v)
        }

        StyleEditorSlider {
            label: "Section header stars"
            from: 0; to: 1; stepSize: 0.05
            value: Night.horizon.headerStars
            valueText: Math.round(value * 100) + "%"
            onMoved: (v) => Night.setHorizon("headerStars", v)
        }
    }

    // ---------- Reset ----------
    Rectangle {
        width: parent.width; height: card.s(34); radius: card.s(12)
        color: rstMa.containsMouse ? Qt.alpha(ThemeBackend.surface1, 0.72) : Qt.alpha(ThemeBackend.surface0, 0.55)
        border.width: 1; border.color: Qt.alpha(ThemeBackend.surface2, 0.35)
        Text {
            anchors.centerIn: parent
            text: "Reset to defaults"
            font.family: ThemeBackend.fontFamily
            font.pixelSize: Math.round(card.s(11.5))
            font.weight: Font.Medium
            color: rstMa.containsMouse ? ThemeBackend.text : ThemeBackend.subtext0
        }
        MouseArea {
            id: rstMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: { Sounds.playSfx("reusables/iconbutton/click.wav", 0.55); Night.resetHorizon(); }
        }
    }
}
