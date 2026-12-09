import QtQuick
import "../../"
import "."

// Compact colour selector swapped into LookEditor's left card when the outer gear button is active.
// Applies immediately to both Night panels (Hub + Control Center): Matugen wallpaper colour or custom accent.
Column {
    id: picker
    spacing: 14

    readonly property var presets: [
        { name: "Cyan Ice",     hex: "#7ed3f0" },
        { name: "Violet Dusk",  hex: "#b79cf6" },
        { name: "Rose Nebula",  hex: "#f29bc0" },
        { name: "Emerald Mist", hex: "#7cd9b4" },
        { name: "Amber Copper", hex: "#efb673" },
        { name: "Ocean Cobalt", hex: "#7da8f6" },
        { name: "Sunset Coral", hex: "#f28f7e" },
        { name: "Lavender Ice", hex: "#c7b8f8" },
        { name: "Mint Aurora",  hex: "#8de8d7" },
        { name: "Silver Mono",  hex: "#c4cfd8" }
    ]

    property real hue: 0.74
    property real sat: 0.68
    property bool dragging: false
    readonly property bool isThemed: Night.colorMode === "theme"
    function activeTheme(id) { return Night.colorMode === "theme" && Night.themeId === id; }

    function syncFromColor(c) {
        if (dragging) return;
        hue = c.hslHue < 0 ? 0.56 : c.hslHue;
        sat = Math.max(0, Math.min(1, c.hslSaturation));
    }
    function toHex(h, s) {
        const c = Qt.hsla(((h % 1) + 1) % 1, Math.max(0, Math.min(1, s)), 0.74, 1);
        const f = v => Math.max(0, Math.min(255, Math.round(v * 255))).toString(16).padStart(2, "0");
        return "#" + f(c.r) + f(c.g) + f(c.b);
    }
    function applyLive(commit) {
        const hex = toHex(hue, sat);
        if (commit) Night.setCustomColor(hex);
        else Night.previewHex = hex;
    }

    Component.onCompleted: syncFromColor(Qt.color(Night.customHex))
    Connections {
        target: Night
        function onCustomHexChanged() { picker.syncFromColor(Qt.color(Night.customHex)); }
    }

    // ---------- Mode toggle: Matugen vs Custom ----------
    Rectangle {
        id: modeBar
        width: parent.width; height: 42; radius: 21
        color: Night.veil
        readonly property bool isCustom: Night.colorMode === "custom" || Night.previewHex !== ""
        readonly property bool themed: Night.colorMode === "theme"
        Rectangle {
            y: 4; width: parent.width / 2 - 4; height: 34; radius: 17
            x: 4 + (modeBar.isCustom ? width : 0)
            visible: !modeBar.themed
            color: Qt.alpha(Night.accent, 0.24)
            border.width: 1; border.color: Qt.alpha(Night.accent, 0.55)
            Behavior on x { NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
        }
        Row {
            anchors.fill: parent
            Item {
                width: parent.width / 2; height: parent.height
                NightText {
                    anchors.centerIn: parent; text: "Matugen"; font.pixelSize: 13; weight: Font.Medium
                    color: (!modeBar.isCustom && !modeBar.themed) || mMa.containsMouse ? Night.text : Night.sub
                }
                MouseArea {
                    id: mMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { Sounds.playSfx("reusables/iconbutton/click.wav"); Night.setColorMode("matugen"); }
                }
            }
            Item {
                width: parent.width / 2; height: parent.height
                NightText {
                    anchors.centerIn: parent; text: "Custom"; font.pixelSize: 13; weight: Font.Medium
                    color: modeBar.isCustom || cMa.containsMouse ? Night.text : Night.sub
                }
                MouseArea {
                    id: cMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { Sounds.playSfx("reusables/iconbutton/click.wav"); Night.setColorMode("custom"); }
                }
            }
        }
    }

    // ---------- Custom Hue slider ----------
    Column {
        width: parent.width; spacing: 6
        Item {
            width: parent.width; height: 16
            NightText { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "Hue"; font.pixelSize: 12; color: Night.sub }
            NightText {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: 12; color: Night.pale
                text: modeBar.themed ? Night.themeId.toUpperCase() : modeBar.isCustom ? (Night.previewHex !== "" ? Night.previewHex : Night.customHex).toUpperCase() : "AUTO"
            }
        }
        Item {
            id: hueBar
            width: parent.width; height: 22
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 10; radius: 5
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.00; color: "#ff7878" }
                    GradientStop { position: 0.17; color: "#f6d876" }
                    GradientStop { position: 0.33; color: "#76e6b6" }
                    GradientStop { position: 0.50; color: "#76e2f8" }
                    GradientStop { position: 0.67; color: "#8c9eff" }
                    GradientStop { position: 0.83; color: "#e685f8" }
                    GradientStop { position: 1.00; color: "#ff7878" }
                }
            }
            Rectangle {
                y: 2; width: 18; height: 18; radius: 9
                x: Math.max(0, Math.min(parent.width - width, picker.hue * (parent.width - width)))
                color: Night.accent; border.width: 2.5; border.color: "#ffffff"
            }
            MouseArea {
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                function pickX(mx, commit) {
                    picker.hue = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                    picker.applyLive(commit);
                }
                onPressed: (e) => { picker.dragging = true; pickX(e.x, false); }
                onPositionChanged: (e) => { if (pressed) pickX(e.x, false); }
                onReleased: (e) => { pickX(e.x, true); picker.dragging = false; }
                onCanceled: { Night.previewHex = ""; picker.dragging = false; }
            }
        }
    }

    // ---------- Custom Saturation slider ----------
    Column {
        width: parent.width; spacing: 6
        Item {
            width: parent.width; height: 16
            NightText { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "Saturation"; font.pixelSize: 12; color: Night.sub }
            NightText {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: 12; color: Night.pale
                text: Math.round(picker.sat * 100) + "%"
            }
        }
        Item {
            width: parent.width; height: 22
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 10; radius: 5
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#cfd6dc" }
                    GradientStop { position: 1.0; color: Qt.hsla(picker.hue, 0.90, 0.72, 1) }
                }
            }
            Rectangle {
                y: 2; width: 18; height: 18; radius: 9
                x: Math.max(0, Math.min(parent.width - width, picker.sat * (parent.width - width)))
                color: Night.accent; border.width: 2.5; border.color: "#ffffff"
            }
            MouseArea {
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                function pickX(mx, commit) {
                    picker.sat = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                    picker.applyLive(commit);
                }
                onPressed: (e) => { picker.dragging = true; pickX(e.x, false); }
                onPositionChanged: (e) => { if (pressed) pickX(e.x, false); }
                onReleased: (e) => { pickX(e.x, true); picker.dragging = false; }
                onCanceled: { Night.previewHex = ""; picker.dragging = false; }
            }
        }
    }

    // ---------- Live 5-shade harmony strip ----------
    Row {
        width: parent.width; spacing: 6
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
                width: Math.floor((parent.width - 24) / 5); height: 32; radius: 10
                color: Qt.alpha(modelData.col, 0.16)
                border.width: 1; border.color: Qt.alpha(modelData.col, 0.40)
                Row {
                    anchors.centerIn: parent; spacing: 4
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: modelData.col }
                    NightText { anchors.verticalCenter: parent.verticalCenter; text: modelData.name; font.pixelSize: 10; color: Night.sub }
                }
            }
        }
    }

    // ---------- Themed palettes (dark · accent · light): a chip in the same language as the colours below ----------
    Column {
        width: parent.width; spacing: 6
        NightText { text: "Themes"; font.pixelSize: 12; color: Night.sub }
        Row {
            width: parent.width; spacing: 8
            Repeater {
                model: [
                    { id: "blood", name: "Blood", dark: "#1a0507", accent: "#b3121f", light: "#e6a3aa" },
                    { id: "espresso", name: "Espresso", dark: "#1a120c", accent: "#7a5c45", light: "#c6a98f" }
                ]
                Rectangle {
                    required property var modelData
                    readonly property bool active: picker.activeTheme(modelData.id)
                    width: (parent.width - 8) / 2; height: 36; radius: 12
                    color: active ? Qt.alpha(Night.accent, 0.18) : thMa.containsMouse ? Qt.alpha(Night.accent, 0.08) : Night.veil
                    border.width: 1
                    border.color: active ? Qt.alpha(Night.accent, 0.55) : thMa.containsMouse ? Night.hair : Qt.alpha(Night.accent, 0)
                    Behavior on color { ColorAnimation { duration: 160 } }
                    Behavior on border.color { ColorAnimation { duration: 160 } }
                    Row {
                        id: themeDots
                        anchors.left: parent.left; anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3
                        Repeater {
                            model: [modelData.dark, modelData.accent, modelData.light]
                            Rectangle {
                                required property var modelData
                                width: 10; height: 10; radius: 5
                                color: modelData
                                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.26)
                            }
                        }
                    }
                    NightText {
                        anchors.left: themeDots.right; anchors.leftMargin: 8
                        anchors.right: parent.right; anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.name; font.pixelSize: 12
                        color: active || thMa.containsMouse ? Night.text : Night.sub
                    }
                    MouseArea {
                        id: thMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { Sounds.playSfx("reusables/iconbutton/click.wav"); Night.setTheme(modelData.id); }
                    }
                }
            }
        }
    }

    // ---------- Preset colours, each named (clicking one switches to Custom live) ----------
    Column {
        width: parent.width; spacing: 6
        NightText { text: "Colours"; font.pixelSize: 12; color: Night.sub }
        Grid {
            id: presetsGrid
            width: parent.width
            columns: 2
            columnSpacing: 8
            rowSpacing: 6
            readonly property real cellW: Math.floor((width - columnSpacing) / columns)
            Repeater {
                model: picker.presets
                Item {
                    id: sw
                    required property var modelData
                    readonly property bool active: modeBar.isCustom && Night.customHex.toLowerCase() === modelData.hex.toLowerCase() && Night.previewHex === ""
                    width: presetsGrid.cellW; height: 36
                    Rectangle {
                        anchors.fill: parent; radius: 12
                        color: sw.active ? Qt.alpha(Night.accent, 0.18)
                                         : swMa.containsMouse ? Qt.alpha(Night.accent, 0.08) : Night.veil
                        border.width: 1
                        border.color: sw.active ? Qt.alpha(Night.accent, 0.55)
                                                : swMa.containsMouse ? Night.hair : Qt.alpha(Night.accent, 0)
                        Behavior on color { ColorAnimation { duration: 160 } }
                        Behavior on border.color { ColorAnimation { duration: 160 } }
                        Rectangle {
                            id: dot
                            anchors.left: parent.left; anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: sw.active ? 12 : 10; height: width; radius: width / 2
                            color: sw.modelData.hex
                            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.26)
                            Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        }
                        NightText {
                            anchors.left: dot.right; anchors.leftMargin: 8
                            anchors.right: parent.right; anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: sw.modelData.name; font.pixelSize: 12
                            color: sw.active || swMa.containsMouse ? Night.text : Night.sub
                        }
                    }
                    MouseArea {
                        id: swMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Sounds.playSfx("reusables/clickbutton/click.wav", 0.65);
                            Night.setCustomColor(sw.modelData.hex);
                            picker.syncFromColor(Qt.color(sw.modelData.hex));
                        }
                    }
                }
            }
        }
    }
}
