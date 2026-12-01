import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../ui"
import "../../ui/expressive"
import "../../services/controllers"
import "../../"
import "."

// The desktop's own menu (right-click on empty desktop): Open Redactor, Claude Code, Restart desktop, Lock screen.
// Opens on a spring from the pointer; rows come in one after another and bump when pressed.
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
    anchors { top: true; bottom: true; left: true; right: true }

    onIsVisibleChanged: {
        if (isVisible) {
            rootContainer.forceActiveFocus();
        } else {
            openAnim.stop();
            closeAnim.restart();
        }
    }

    mask: Region {
        item: (desktopMenuWindow.isVisible || menuContainer.animProgress > 0.001) ? maskTarget : null
    }

    function s(val) { return Scaler.s(val); }

    property bool isVisible: DesktopMenuController.isVisible
    property real targetX: DesktopMenuController.targetX - frameInset
    property real targetY: DesktopMenuController.targetY - frameInset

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
        Sounds.playSfx("reusables/clickbutton/click.wav", 0.55);
    }

    Component.onCompleted: {
        if (desktopMenuWindow.isVisible) Qt.callLater(desktopMenuWindow.playOpenAnimation);
    }

    readonly property real cornerRadius: Math.max(s(16), Math.min(s(22), ThemeBackend.clampedBorderRadius + s(4)))
    readonly property real menuWidth: s(196)
    readonly property real menuHeight: contentCol.implicitHeight + s(12)
    readonly property real menuOffset: s(4)

    readonly property real clampedX: {
        const margin = s(10);
        if (targetX + menuWidth > desktopMenuWindow.width - margin)
            return Math.max(margin, targetX - menuWidth - menuOffset);
        return Math.max(margin, Math.min(desktopMenuWindow.width - menuWidth - margin, targetX + menuOffset));
    }
    readonly property real clampedY: {
        const margin = s(10);
        if (targetY + menuHeight > desktopMenuWindow.height - margin)
            return Math.max(margin, targetY - menuHeight - menuOffset);
        return Math.max(margin, Math.min(desktopMenuWindow.height - menuHeight - margin, targetY + menuOffset));
    }

    visible: isVisible || menuContainer.animProgress > 0.001

    readonly property string monitorName: (desktopMenuWindow.screen && desktopMenuWindow.screen.name)
        ? desktopMenuWindow.screen.name
        : ((DesktopMenuController.screen && DesktopMenuController.screen.name) ? DesktopMenuController.screen.name : "")

    readonly property string redactorLabel: {
        if (typeof I18n !== "undefined" && typeof I18n.t === "function") {
            const val = I18n.t("guide.display.widgets.open", "Open Redactor");
            if (val && val !== "guide.display.widgets.open") return val;
        }
        return "Open Redactor";
    }

    function scriptDir() { return (typeof Caching !== "undefined" && Caching.anserinDir) ? Caching.anserinDir : ""; }

    function openRedactor() {
        DesktopMenuController.hide();
        const dir = scriptDir();
        Quickshell.execDetached(["bash", dir ? (dir + "/scripts/redactor.sh") : "redactor.sh", monitorName, ""]);
    }

    function openClaude() {
        const target = desktopMenuWindow.screen;
        DesktopMenuController.hide();
        ClaudePanel.open(target);
    }

    function reloadShell() {
        DesktopMenuController.hide();
        Quickshell.execDetached(["bash", scriptDir() + "/scripts/reload.sh"]);
    }

    function lockScreen() {
        DesktopMenuController.hide();
        Quickshell.execDetached(["bash", scriptDir() + "/scripts/lock.sh"]);
    }

    function run(act) {
        if (act === "redactor") openRedactor();
        else if (act === "claude") openClaude();
        else if (act === "reload") reloadShell();
        else if (act === "lock") lockScreen();
    }

    Item {
        id: rootContainer
        anchors.fill: parent
        focus: desktopMenuWindow.isVisible
        Keys.onEscapePressed: DesktopMenuController.hide()

        onActiveFocusChanged: {
            if (!activeFocus && desktopMenuWindow.isVisible && menuContainer.animProgress > 0.5)
                DesktopMenuController.hide();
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
                spring: ExMotion.qtSpring("spatialDefault")
                damping: ExMotion.qtDamping("spatialDefault")
                epsilon: 0.002
            }
            NumberAnimation {
                id: closeAnim
                target: menuContainer
                property: "animProgress"
                to: 0.0
                duration: ExMotion.fast
                easing.type: Easing.InQuad
            }

            x: desktopMenuWindow.clampedX
            y: desktopMenuWindow.clampedY
            width: desktopMenuWindow.menuWidth
            height: desktopMenuWindow.menuHeight
            radius: desktopMenuWindow.cornerRadius
            color: menuGlass.active ? "transparent" : ThemeBackend.base
            border.width: 1
            border.color: Qt.alpha(ThemeBackend.surface2, 0.5)
            clip: true

            opacity: Math.max(0, Math.min(1, animProgress * 1.4))
            transform: Scale {
                origin.x: Math.max(0, Math.min(menuContainer.width, desktopMenuWindow.targetX - desktopMenuWindow.clampedX))
                origin.y: Math.max(0, Math.min(menuContainer.height, desktopMenuWindow.targetY - desktopMenuWindow.clampedY))
                xScale: 0.86 + 0.14 * menuContainer.animProgress
                yScale: 0.86 + 0.14 * menuContainer.animProgress
            }

            WallpaperBlur {
                id: menuGlass
                anchors.fill: parent
                radius: parent.radius
            }

            ColumnLayout {
                id: contentCol
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.margins: desktopMenuWindow.s(6)
                spacing: desktopMenuWindow.s(2)

                Repeater {
                    model: [
                        { act: "redactor", icon: "󰕰", label: desktopMenuWindow.redactorLabel, primary: true },
                        { act: "claude",   icon: "",   label: "Claude Code",                    primary: false },
                        { act: "reload",   icon: "󰑐", label: "Restart desktop",                primary: false },
                        { act: "lock",     icon: "󰌾", label: "Lock screen",                    primary: false }
                    ]
                    DesktopMenuRow {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        icon: modelData.icon
                        iconPath: modelData.act === "claude" ? ClaudePanel.iconPath : ""
                        label: modelData.label
                        primary: modelData.primary
                        // rows arrive one after another (~35 ms apart) on the same open spring
                        enter: Math.max(0, Math.min(1.2, (menuContainer.animProgress - index * 0.09) / (1 - index * 0.09)))
                        onActivated: desktopMenuWindow.run(modelData.act)
                    }
                }
            }
        }
    }
}
