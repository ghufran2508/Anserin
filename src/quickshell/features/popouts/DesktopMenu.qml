import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../../ui"
import "../../ui/expressive"
import "../../services/controllers"
import "../panel"
import "../../"

// Redesigned Expressive Right-Click Desktop Quick Action Menu:
// - Bouncy M3 Expressive spring entrance from cursor origin + real Anserin SFX
// - Top 4 Quick Action pill tiles (Theme Dark/Light with 1240ms Circular Reveal, Redactor, Left Panel, Control Center)
// - Direct Left Panel jump rows (Music, Weather, System)
// - Separate Full-Screen Studio launchers (Open Redactor, Edit Panel, Custom Lock Screen)
// - Claude Code, Restart Desktop & Lock Screen actions
PanelWindow {
    id: desktopMenuWindow
    readonly property int frameInset: ScreenEdges.inset(screen)
    margins { top: frameInset; bottom: frameInset; left: frameInset; right: frameInset }

    screen: DesktopMenuController.screen

    WlrLayershell.namespace: "desktopmenu"
    WlrLayershell.layer: WlrLayer.Bottom
    focusable: desktopMenuWindow.isVisible
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    onIsVisibleChanged: {
        if (isVisible) {
            rootContainer.forceActiveFocus();
            Sounds.playSfx("reusables/clickbutton/click.wav", 0.55);
        } else {
            openAnim.stop();
            closeAnim.restart();
        }
    }

    mask: Region {
        item: (desktopMenuWindow.isVisible || menuContainer.animProgress > 0.001) ? maskTarget : null
    }

    anchors { top: true; bottom: true; left: true; right: true }

    function s(val) { return (typeof Scaler !== "undefined") ? Scaler.s(val) : val; }

    property bool isVisible: DesktopMenuController.isVisible
    property real targetX: DesktopMenuController.targetX - frameInset
    property real targetY: DesktopMenuController.targetY - frameInset
    property int configRevision: 0

    Connections {
        target: DesktopMenuController
        function onMenuTriggered() { desktopMenuWindow.playOpenAnimation(); }
    }

    function playOpenAnimation() {
        rootContainer.forceActiveFocus();
        closeAnim.stop();
        openAnim.stop();
        menuContainer.animProgress = 0.0;
        openAnim.restart();
    }

    Component.onCompleted: {
        if (desktopMenuWindow.isVisible) Qt.callLater(desktopMenuWindow.playOpenAnimation);
    }

    Connections {
        target: (typeof Config !== "undefined") ? Config : null
        ignoreUnknownSignals: true
        function onSettingsLoaded() { desktopMenuWindow.configRevision++; }
    }

    readonly property bool isLight: ThemeBackend.isLightTheme
    readonly property color accent: ThemeBackend.mauve
    readonly property color accent2: ThemeBackend.sapphire
    readonly property color onAccent: {
        const lum = 0.2126 * accent.r + 0.7152 * accent.g + 0.0722 * accent.b;
        return lum > 0.52 ? "#0b0e14" : "#ffffff";
    }
    readonly property real cornerRadius: Math.max(s(18), Math.min(s(24), ThemeBackend.clampedBorderRadius + s(4)))

    readonly property real menuWidth: s(252)
    readonly property real menuHeight: contentCol.implicitHeight + s(20)
    readonly property real menuOffset: s(4)

    readonly property real clampedX: {
        const margin = s(10);
        if (targetX + menuWidth > desktopMenuWindow.width - margin) {
            return Math.max(margin, targetX - menuWidth - menuOffset);
        }
        return Math.max(margin, Math.min(desktopMenuWindow.width - menuWidth - margin, targetX + menuOffset));
    }
    readonly property real clampedY: {
        const margin = s(10);
        if (targetY + menuHeight > desktopMenuWindow.height - margin) {
            return Math.max(margin, targetY - menuHeight - menuOffset);
        }
        return Math.max(margin, Math.min(desktopMenuWindow.height - menuHeight - margin, targetY + menuOffset));
    }

    visible: isVisible || menuContainer.animProgress > 0.001

    readonly property string monitorName: (desktopMenuWindow.screen && desktopMenuWindow.screen.name)
        ? desktopMenuWindow.screen.name
        : ((DesktopMenuController.screen && DesktopMenuController.screen.name) ? DesktopMenuController.screen.name : "")

    function runAnserinIpc(args) {
        Quickshell.execDetached(["quickshell", "-p", Caching.mainQml, "ipc", "call"].concat(args));
    }

    function openRedactor() {
        DesktopMenuController.hide();
        const dir = (typeof Caching !== "undefined" && Caching.anserinDir) ? Caching.anserinDir : "";
        Quickshell.execDetached(["bash", dir ? (dir + "/scripts/redactor.sh") : "redactor.sh", monitorName, ""]);
    }

    function openEditPanel() {
        DesktopMenuController.hide();
        PanelLayout.startEdit(monitorName);
    }

    function openLockStudio() {
        DesktopMenuController.hide();
        runAnserinIpc(["lock-redactor", "open", monitorName]);
    }

    function openLeftPanel(pageId) {
        DesktopMenuController.hide();
        runAnserinIpc(["main", "handleCommand", "open", "blankpanel", pageId || ""]);
    }

    function openControlCenter() {
        DesktopMenuController.hide();
        runAnserinIpc(["main", "handleCommand", "open", "controlcenter", ""]);
    }

    function toggleThemeMode() {
        ThemeBackend.markRevealOrigin(desktopMenuWindow.targetX, desktopMenuWindow.targetY);
        DesktopMenuController.hide();
        if (typeof Matugen !== "undefined" && typeof Matugen.setColorMode === "function") {
            Matugen.setColorMode(ThemeBackend.isLightTheme ? "dark" : "light");
        }
    }

    function reloadShell() {
        DesktopMenuController.hide();
        const dir = (typeof Caching !== "undefined" && Caching.anserinDir) ? Caching.anserinDir : "";
        Quickshell.execDetached(["bash", dir + "/scripts/reload.sh"]);
    }

    function openClaude() {
        const target = desktopMenuWindow.screen;
        DesktopMenuController.hide();
        ClaudePanel.open(target);
    }

    function lockScreen() {
        DesktopMenuController.hide();
        const dir = (typeof Caching !== "undefined" && Caching.anserinDir) ? Caching.anserinDir : "";
        Quickshell.execDetached(["bash", dir + "/scripts/lock.sh"]);
    }

    Item {
        id: rootContainer
        anchors.fill: parent
        focus: desktopMenuWindow.isVisible
        Keys.onEscapePressed: DesktopMenuController.hide()

        onActiveFocusChanged: {
            if (!activeFocus && desktopMenuWindow.isVisible && menuContainer.animProgress > 0.5) {
                DesktopMenuController.hide();
            }
        }

        Item {
            id: maskTarget
            x: desktopMenuWindow.clampedX
            y: desktopMenuWindow.clampedY
            width: desktopMenuWindow.menuWidth
            height: desktopMenuWindow.menuHeight
        }

        Rectangle {
            id: menuContainer
            property real animProgress: 0.0

            SpringAnimation {
                id: openAnim
                target: menuContainer
                property: "animProgress"
                to: 1.0
                spring: ExMotion.qtSpring("spatialFast")
                damping: ExMotion.qtDamping("spatialFast")
                epsilon: 0.002
            }

            NumberAnimation {
                id: closeAnim
                target: menuContainer
                property: "animProgress"
                to: 0.0
                duration: 95
                easing.type: Easing.InQuad
                onFinished: { if (!desktopMenuWindow.isVisible) menuContainer.animProgress = 0.0; }
            }

            x: desktopMenuWindow.clampedX
            y: desktopMenuWindow.clampedY
            width: desktopMenuWindow.menuWidth
            height: desktopMenuWindow.menuHeight
            radius: desktopMenuWindow.cornerRadius
            color: menuGlass.active ? "transparent" : Qt.rgba(ThemeBackend.mantle.r, ThemeBackend.mantle.g, ThemeBackend.mantle.b, 0.96)
            border.width: 1
            border.color: Qt.rgba(desktopMenuWindow.accent.r, desktopMenuWindow.accent.g, desktopMenuWindow.accent.b, 0.34)
            clip: true

            opacity: Math.max(0, Math.min(1, animProgress * 1.25))
            transform: Scale {
                origin.x: Math.max(0, Math.min(menuContainer.width, desktopMenuWindow.targetX - desktopMenuWindow.clampedX))
                origin.y: Math.max(0, Math.min(menuContainer.height, desktopMenuWindow.targetY - desktopMenuWindow.clampedY))
                xScale: 0.84 + 0.16 * menuContainer.animProgress
                yScale: 0.84 + 0.16 * menuContainer.animProgress
            }

            WallpaperBlur {
                id: menuGlass
                anchors.fill: parent
                radius: parent.radius
            }

            ColumnLayout {
                id: contentCol
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.margins: desktopMenuWindow.s(10)
                spacing: desktopMenuWindow.s(7)

                // ── Top 4 Quick Action Pill Tiles ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: desktopMenuWindow.s(6)

                    Repeater {
                        model: [
                            { ic: desktopMenuWindow.isLight ? "󰖔" : "󰖙", tip: "Theme",   act: "theme"   },
                            { ic: "󰏫",                                      tip: "Widgets", act: "widgets" },
                            { ic: "󰀻",                                      tip: "Panel",   act: "panel"   },
                            { ic: "󰒓",                                      tip: "Control", act: "control" }
                        ]
                        Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            height: desktopMenuWindow.s(44)
                            radius: tileMa.pressed ? desktopMenuWindow.s(12) : desktopMenuWindow.s(16)
                            Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                            scale: tileMa.pressed ? 0.93 : 1.0
                            Behavior on scale { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                            color: tileMa.containsMouse
                                ? Qt.rgba(desktopMenuWindow.accent.r, desktopMenuWindow.accent.g, desktopMenuWindow.accent.b, 0.22)
                                : Qt.rgba(ThemeBackend.surface0.r, ThemeBackend.surface0.g, ThemeBackend.surface0.b, 0.78)

                            Column {
                                anchors.centerIn: parent; spacing: desktopMenuWindow.s(1)
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.ic; font.family: ThemeBackend.iconFont; font.pixelSize: Math.round(desktopMenuWindow.s(15)); color: desktopMenuWindow.accent }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.tip; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(desktopMenuWindow.s(9)); font.weight: Font.DemiBold; color: ThemeBackend.subtext0 }
                            }
                            MouseArea {
                                id: tileMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Sounds.playSfx("reusables/clickbutton/click.wav", 0.7);
                                    if (modelData.act === "theme") desktopMenuWindow.toggleThemeMode();
                                    else if (modelData.act === "widgets") desktopMenuWindow.openRedactor();
                                    else if (modelData.act === "panel") desktopMenuWindow.openLeftPanel("");
                                    else if (modelData.act === "control") desktopMenuWindow.openControlCenter();
                                }
                            }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.45) }

                // ── Jump to Left Panel ──
                Text { text: "LEFT PANEL"; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(desktopMenuWindow.s(9)); font.weight: Font.Bold; color: ThemeBackend.subtext1; Layout.leftMargin: desktopMenuWindow.s(6) }

                Repeater {
                    model: [
                        { ic: "󰎈", label: "Music & Equalizer", page: "music"   },
                        { ic: "󰖛", label: "Weather & Calendar", page: "weather" },
                        { ic: "󰍛", label: "System Monitor",    page: "system"  }
                    ]
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true; height: desktopMenuWindow.s(32)
                        radius: jpMa.containsMouse ? desktopMenuWindow.s(12) : desktopMenuWindow.s(9)
                        Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                        color: jpMa.containsMouse ? Qt.rgba(desktopMenuWindow.accent.r, desktopMenuWindow.accent.g, desktopMenuWindow.accent.b, 0.18) : "transparent"

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: desktopMenuWindow.s(10); anchors.rightMargin: desktopMenuWindow.s(10); spacing: desktopMenuWindow.s(10)
                            Text { text: modelData.ic; font.family: ThemeBackend.iconFont; font.pixelSize: Math.round(desktopMenuWindow.s(14)); color: desktopMenuWindow.accent }
                            Text { text: modelData.label; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(desktopMenuWindow.s(11.5)); font.weight: Font.Medium; color: ThemeBackend.text; Layout.fillWidth: true }
                        }
                        MouseArea {
                            id: jpMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { Sounds.playSfx("reusables/clickbutton/click.wav", 0.7); desktopMenuWindow.openLeftPanel(modelData.page); }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.45) }

                // ── Dedicated Full-Screen Studios ──
                Text { text: "EDIT STUDIOS"; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(desktopMenuWindow.s(9)); font.weight: Font.Bold; color: ThemeBackend.subtext1; Layout.leftMargin: desktopMenuWindow.s(6) }

                Repeater {
                    model: [
                        { ic: "󰕮", label: "Open Redactor",      sub: "Widgets & Layout", act: "redactor" },
                        { ic: "󰀻", label: "Edit Panel",         sub: "Sidebar & Styles", act: "panel"    },
                        { ic: "󰌾", label: "Custom Lock Screen", sub: "Clock & Modules",  act: "lock"     }
                    ]
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true; height: desktopMenuWindow.s(36)
                        radius: stMa.containsMouse ? desktopMenuWindow.s(12) : desktopMenuWindow.s(9)
                        Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                        color: stMa.containsMouse ? Qt.rgba(ThemeBackend.surface1.r, ThemeBackend.surface1.g, ThemeBackend.surface1.b, 0.72) : "transparent"

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: desktopMenuWindow.s(10); anchors.rightMargin: desktopMenuWindow.s(10); spacing: desktopMenuWindow.s(10)
                            Text { text: modelData.ic; font.family: ThemeBackend.iconFont; font.pixelSize: Math.round(desktopMenuWindow.s(15)); color: desktopMenuWindow.accent2 }
                            Column {
                                Layout.fillWidth: true; spacing: 0
                                Text { text: modelData.label; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(desktopMenuWindow.s(11.5)); font.weight: Font.DemiBold; color: ThemeBackend.text }
                                Text { text: modelData.sub;   font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(desktopMenuWindow.s(9)); color: ThemeBackend.subtext1 }
                            }
                            Text { text: "󰅂"; font.family: ThemeBackend.iconFont; font.pixelSize: Math.round(desktopMenuWindow.s(12)); color: ThemeBackend.subtext1 }
                        }
                        MouseArea {
                            id: stMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Sounds.playSfx("reusables/clickbutton/click.wav", 0.7);
                                if (modelData.act === "redactor") desktopMenuWindow.openRedactor();
                                else if (modelData.act === "panel") desktopMenuWindow.openEditPanel();
                                else if (modelData.act === "lock") desktopMenuWindow.openLockStudio();
                            }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.45) }

                // ── Session & Tools Footer ──
                RowLayout {
                    Layout.fillWidth: true; spacing: desktopMenuWindow.s(6)
                    Repeater {
                        model: [
                            { ic: "󰚩", tip: "Claude",  act: "claude" },
                            { ic: "󰑐", tip: "Restart", act: "reload" },
                            { ic: "󰌾", tip: "Lock",    act: "lock"   }
                        ]
                        Rectangle {
                            required property var modelData
                            Layout.fillWidth: true; height: desktopMenuWindow.s(30)
                            radius: ftMa.pressed ? desktopMenuWindow.s(9) : desktopMenuWindow.s(12)
                            Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                            color: ftMa.containsMouse
                                ? (modelData.act === "lock" ? Qt.rgba(ThemeBackend.red.r, ThemeBackend.red.g, ThemeBackend.red.b, 0.22) : Qt.rgba(ThemeBackend.surface1.r, ThemeBackend.surface1.g, ThemeBackend.surface1.b, 0.85))
                                : Qt.rgba(ThemeBackend.surface0.r, ThemeBackend.surface0.g, ThemeBackend.surface0.b, 0.65)
                            Row {
                                anchors.centerIn: parent; spacing: desktopMenuWindow.s(4)
                                Text { text: modelData.ic; font.family: ThemeBackend.iconFont; font.pixelSize: Math.round(desktopMenuWindow.s(12)); color: modelData.act === "lock" ? ThemeBackend.red : ThemeBackend.subtext0 }
                                Text { text: modelData.tip; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(desktopMenuWindow.s(10)); font.weight: Font.Medium; color: ThemeBackend.text }
                            }
                            MouseArea {
                                id: ftMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Sounds.playSfx("reusables/clickbutton/click.wav", 0.7);
                                    if (modelData.act === "claude") desktopMenuWindow.openClaude();
                                    else if (modelData.act === "reload") desktopMenuWindow.reloadShell();
                                    else if (modelData.act === "lock") desktopMenuWindow.lockScreen();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
