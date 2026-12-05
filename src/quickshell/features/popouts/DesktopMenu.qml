import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "../../ui"
import "../../ui/expressive"
import "../../services/controllers"
import "../../"
import "."

// The desktop's own menu (right-click on empty desktop): Edit widget, Claude Code, Restart desktop, Lock screen.
// A radial menu: a round hub in the accent colour at the pointer, glass bubbles springing out around it one
// after another. Hovering a bubble shows its name in the hub; a picked bubble flies into the hub, then runs.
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
        pickAnim.stop();
        desktopMenuWindow.pickedIndex = -1;
        desktopMenuWindow.pickProgress = 0;
        desktopMenuWindow.hoverIndex = -1;
        menuContainer.animProgress = 0.0;
        openAnim.restart();
        Sounds.playSfx("reusables/clickbutton/click.wav", 0.55);
    }

    Component.onCompleted: {
        if (desktopMenuWindow.isVisible) Qt.callLater(desktopMenuWindow.playOpenAnimation);
    }

    // ring geometry: the hub in the middle, the bubbles on a circle around it
    readonly property real hubSize: s(76)
    readonly property real bubbleSize: s(50)
    readonly property real ringRadius: s(84)
    readonly property real reach: ringRadius + bubbleSize * 0.6 + s(8)
    // the click point, moved in so the whole ring stays on screen
    readonly property real centerX: Math.max(reach + s(6), Math.min(desktopMenuWindow.width - reach - s(6), targetX))
    readonly property real centerY: Math.max(reach + s(6), Math.min(desktopMenuWindow.height - reach - s(6), targetY))

    readonly property var items: [
        { act: "redactor", icon: "󰕰", label: desktopMenuWindow.redactorLabel },
        { act: "claude",   icon: "",          label: "Claude Code" },
        { act: "reload",   icon: "󰑐", label: "Restart desktop" },
        { act: "lock",     icon: "󰌾", label: "Lock screen" }
    ]
    property int hoverIndex: -1
    property int pickedIndex: -1
    property real pickProgress: 0

    visible: isVisible || menuContainer.animProgress > 0.001

    readonly property string monitorName: (desktopMenuWindow.screen && desktopMenuWindow.screen.name)
        ? desktopMenuWindow.screen.name
        : ((DesktopMenuController.screen && DesktopMenuController.screen.name) ? DesktopMenuController.screen.name : "")

    readonly property string redactorLabel: {
        if (typeof I18n !== "undefined" && typeof I18n.t === "function") {
            const val = I18n.t("guide.display.widgets.open", "Edit widget");
            if (val && val !== "guide.display.widgets.open") return val;
        }
        return "Edit widget";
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

    // a bubble was clicked: it flies into the hub (≈0.26 s), then its action runs and the menu closes
    function pick(i) {
        if (pickedIndex >= 0 || i < 0 || i >= items.length) return;
        pickedIndex = i;
        hoverIndex = -1;
        Sounds.playSfx("reusables/clickbutton/click.wav", 0.7);
        pickAnim.restart();
    }

    NumberAnimation {
        id: pickAnim
        target: desktopMenuWindow
        property: "pickProgress"
        from: 0; to: 1
        duration: 260
        easing.type: Easing.InOutCubic
        onFinished: {
            const i = desktopMenuWindow.pickedIndex;
            if (i >= 0 && i < desktopMenuWindow.items.length) desktopMenuWindow.run(desktopMenuWindow.items[i].act);
        }
    }

    Item {
        id: rootContainer
        anchors.fill: parent
        focus: desktopMenuWindow.isVisible
        Keys.onEscapePressed: DesktopMenuController.hide()

        onActiveFocusChanged: {
            if (!activeFocus && desktopMenuWindow.isVisible && menuContainer.animProgress > 0.5 && desktopMenuWindow.pickedIndex < 0)
                DesktopMenuController.hide();
        }

        Item {
            id: maskTarget
            x: desktopMenuWindow.centerX - desktopMenuWindow.reach
            y: desktopMenuWindow.centerY - desktopMenuWindow.reach
            width: desktopMenuWindow.reach * 2
            height: width
        }

        Item {
            id: menuContainer
            property real animProgress: 0.0
            readonly property bool glassOn: ringGlass.active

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
                duration: ExMotion.normal
                easing.type: Easing.InQuad
            }

            x: maskTarget.x; y: maskTarget.y
            width: maskTarget.width; height: maskTarget.height

            // the menu opens under the pointer, so a second right-click lands on it: any right-click here, or a
            // click on the empty space between the bubbles, closes it (bubbles and hub take only left clicks)
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                enabled: desktopMenuWindow.isVisible && desktopMenuWindow.pickedIndex < 0
                onClicked: DesktopMenuController.hide()
            }

            // where bubble i sits at this moment (centre, in this item), its size factor and opacity
            function enterOf(i) {
                const d = i * 0.08;
                return Math.max(0, Math.min(1.2, (animProgress - d) / (1 - d)));
            }
            function radiusOf(i) { return desktopMenuWindow.ringRadius * enterOf(i) * (1 - desktopMenuWindow.pickProgress); }
            function angleOf(i) { return (-90 + i * 360 / desktopMenuWindow.items.length - (1 - Math.min(1, enterOf(i))) * 40) * Math.PI / 180; }
            function bubbleX(i) { return width / 2 + Math.cos(angleOf(i)) * radiusOf(i); }
            function bubbleY(i) { return height / 2 + Math.sin(angleOf(i)) * radiusOf(i); }
            function bubbleScale(i) { return (0.35 + 0.65 * enterOf(i)) * (1 - 0.45 * desktopMenuWindow.pickProgress); }
            function bubbleOpacity(i) {
                const pk = desktopMenuWindow.pickProgress;
                const fade = i === desktopMenuWindow.pickedIndex ? 1 - pk * pk : 1 - pk;
                return Math.min(1, enterOf(i) * 1.4) * fade;
            }

            // one frosted wallpaper for the whole ring, cut to the bubble circles
            // (not hidden by glassOn: the blur only turns on while its parent is visible)
            Item {
                anchors.fill: parent
                opacity: Math.min(1, menuContainer.animProgress * 1.4) * (1 - desktopMenuWindow.pickProgress)
                layer.enabled: menuContainer.glassOn
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: bubbleMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 0.15
                }
                WallpaperBlur {
                    id: ringGlass
                    anchors.fill: parent
                    radius: 0
                    rim: 0
                }
            }

            Item {
                id: bubbleMask
                anchors.fill: parent
                visible: false
                layer.enabled: menuContainer.glassOn
                Repeater {
                    model: desktopMenuWindow.items.length
                    Rectangle {
                        required property int index
                        readonly property Item twin: bubbles.itemAt(index)
                        width: desktopMenuWindow.bubbleSize; height: width
                        radius: width / 2
                        x: menuContainer.bubbleX(index) - width / 2
                        y: menuContainer.bubbleY(index) - height / 2
                        scale: menuContainer.bubbleScale(index) * (twin ? twin.growth : 1)
                        color: "white"
                    }
                }
            }

            Repeater {
                id: bubbles
                model: desktopMenuWindow.items
                RadialBubble {
                    required property var modelData
                    required property int index
                    width: desktopMenuWindow.bubbleSize; height: width
                    x: menuContainer.bubbleX(index) - width / 2
                    y: menuContainer.bubbleY(index) - height / 2
                    scale: menuContainer.bubbleScale(index)
                    opacity: menuContainer.bubbleOpacity(index)
                    glass: menuContainer.glassOn
                    icon: modelData.icon
                    iconPath: modelData.act === "claude" ? ClaudePanel.iconPath : ""
                    interactive: desktopMenuWindow.isVisible && desktopMenuWindow.pickedIndex < 0
                    onHoveredChanged: {
                        if (hovered) desktopMenuWindow.hoverIndex = index;
                        else if (desktopMenuWindow.hoverIndex === index) desktopMenuWindow.hoverIndex = -1;
                    }
                    onActivated: desktopMenuWindow.pick(index)
                }
            }

            RadialHub {
                readonly property var pickedItem: desktopMenuWindow.pickedIndex >= 0 ? desktopMenuWindow.items[desktopMenuWindow.pickedIndex] : null
                width: desktopMenuWindow.hubSize; height: width
                anchors.centerIn: parent
                scale: 0.55 + 0.45 * menuContainer.animProgress
                opacity: Math.min(1, menuContainer.animProgress * 1.6)
                open: Math.min(1, menuContainer.animProgress)
                label: desktopMenuWindow.hoverIndex >= 0 ? desktopMenuWindow.items[desktopMenuWindow.hoverIndex].label : ""
                picked: pickedItem !== null
                pickedIcon: pickedItem ? pickedItem.icon : ""
                pickedIconPath: pickedItem && pickedItem.act === "claude" ? ClaudePanel.iconPath : ""
                onCloseRequested: DesktopMenuController.hide()
            }
        }
    }
}
