import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import "../../"
import "../../ui"
import "../clipboard"
import "ClipboardFilter.js" as ClipFilter

PanelWindow {
    id: clipboardWindow
    readonly property int frameInset: ScreenEdges.inset(screen)
    margins { top: frameInset; bottom: frameInset; left: frameInset; right: frameInset }

    screen: ClipboardController.screen

    WlrLayershell.namespace: "qs-clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    focusable: clipboardWindow.isVisible
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    mask: Region { item: topBarHole; intersection: Intersection.Xor }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    function s(val) {
        return (typeof Scaler !== "undefined" && Scaler.s) ? Scaler.s(val) : val;
    }

    function closeClipboard() {
        ClipboardController.hide();
    }

    property bool isVisible: ClipboardController.isVisible
    property int configRevision: 0
    property bool isDirty: true

    Connections {
        target: (typeof Config !== "undefined") ? Config : null
        function onSettingsLoaded() {
            ClipboardController.hide();
            clipboardWindow.configRevision++;
        }
    }

    property var rawBarSettings: {
        let dummy = configRevision;
        return (typeof Config !== "undefined" && Config.rawSettings && Config.rawSettings.bar) ? Config.rawSettings.bar : ({});
    }
    property string barPosition: (rawBarSettings && rawBarSettings.position !== undefined) ? rawBarSettings.position : "top"
    // the Anserin interface has no Bar: nothing keeps room for it
    property bool barAutohide: true   // there is no Bar

    readonly property bool isFullscreenActive: {
        if (ScreenEdges.modern) return ScreenEdges.fullscreen(screen);
        try {
            if (typeof Hyprland !== "undefined" && Hyprland.focusedWorkspace) {
                return Boolean(Hyprland.focusedWorkspace.hasFullscreen || (Hyprland.activeToplevel && Hyprland.activeToplevel.fullscreen));
            }
        } catch (e) {}
        return false;
    }

    readonly property bool isBarEffectivelyHidden: barAutohide || isFullscreenActive

    property string attachEdge: {
        if (barPosition === "bottom") return "top";
        if (barPosition === "left") return "right";
        if (barPosition === "right") return "left";
        return "bottom";
    }

    property bool _ready: false

    onBarPositionChanged: {
        if (_ready) ClipboardController.hide();
    }

    property bool isSideAttached: attachEdge === "left" || attachEdge === "right"

    property real cornerRadius: ThemeBackend.borderRadius <= 16 ? ThemeBackend.borderRadius * 2 : Math.min(32, 32 - 16 * Math.exp(-(ThemeBackend.borderRadius - 16) / 12))
    property real outerCornerRadius: cornerRadius

    property real baseLauncherWidth: isSideAttached ? Math.round(s(460) / 1.1) : Math.round(s(680) / 1.15)
    property int maxVisibleClips: isSideAttached ? 7 : 6

    property real targetLauncherHeight: {
        let count = Math.min(clipBoxModel.count, maxVisibleClips);
        if (count <= 0) {
            return s(64);
        }
        let hasPinned = false;
        let hasUnpinned = false;
        for (let i = 0; i < count; i++) {
            let item = clipBoxModel.get(i);
            if (item) {
                if (item.pinned) hasPinned = true;
                else hasUnpinned = true;
            }
        }
        let sectionCount = (hasPinned ? 1 : 0) + (hasUnpinned ? 1 : 0);
        let sectionH = sectionCount === 2 ? s(48) : (sectionCount === 1 ? s(22) : 0);
        return s(70) + sectionH + (count * s(56));
    }

    property real animatedLauncherHeight: targetLauncherHeight
    Behavior on animatedLauncherHeight {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutCubic
        }
    }

    visible: isVisible || container.animProgress > 0.001

    property var allFetchedClips: []
    property int clipPageSize: 60
    property int clipOffset: 0
    property bool hasMoreClips: true
    property bool fetchPending: false

    property string expandedClipId: ""
    property string expandedClipFullText: ""
    property bool isClearingClips: false

    property bool isKeyboardNav: false
    property string pendingQuery: ""

    function grabInputFocus() {
        searchInput.forceActiveFocus();
        if (typeof searchInput.forceInputFocus === "function") {
            searchInput.forceInputFocus();
        }
    }

    function toggleExpandCurrent() {
        if (clipList.currentIndex >= 0 && clipList.currentItem && typeof clipList.currentItem.toggleExpand === "function") {
            clipList.currentItem.toggleExpand();
        }
    }

    ListModel {
        id: clipBoxModel
    }

    Process {
        id: clipWatcher
        running: true
        command: ["wl-paste", "--watch", "echo", "1"]
        stdout: SplitParser {
            onRead: (data) => {
                if (clipboardWindow.isVisible) {
                    clipWatchDebounce.restart();
                } else {
                    clipboardWindow.isDirty = true;
                }
            }
        }
    }

    Timer {
        id: clipWatchDebounce
        interval: 150
        repeat: false
        onTriggered: {
            clipboardWindow.refreshClips();
        }
    }

    Process {
        id: fullTextFetcher
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                let t = this.text;
                clipboardWindow.expandedClipFullText = (t && t.length > 0) ? t : "";
            }
        }
    }

    function fetchFullText(id) {
        clipboardWindow.expandedClipFullText = "";
        clipboardWindow.expandedClipId = id ? id.toString() : "";
        if (clipboardWindow.expandedClipId !== "") {
            fullTextFetcher.command = ["cliphist", "decode", clipboardWindow.expandedClipId];
            fullTextFetcher.running = true;
        }
    }

    function isSubsequence(sub, str) {
        return ClipFilter.isSubsequence(sub, str);
    }

    function syncClipBoxModel(targetItems) {
        for (let i = 0; i < targetItems.length; i++) {
            let item = targetItems[i];
            if (i < clipBoxModel.count) {
                let cur = clipBoxModel.get(i);
                if (cur.id !== item.id || cur.pinned !== item.pinned || cur.content !== item.content || cur.type !== item.type || cur.sectionCategory !== item.sectionCategory || cur.score !== item.score) {
                    clipBoxModel.set(i, item);
                }
            } else {
                clipBoxModel.append(item);
            }
        }

        while (clipBoxModel.count > targetItems.length) {
            clipBoxModel.remove(clipBoxModel.count - 1);
        }
    }

    function executeClipFilter(query) {
        clipboardWindow.isKeyboardNav = false;
        if (keyboardNavTimer.running) keyboardNavTimer.stop();

        let pinnedLabel = typeof I18n !== "undefined" ? I18n.t("clipboard.pinned", "Pinned") : "Pinned";
        let recentLabel = typeof I18n !== "undefined" ? I18n.t("clipboard.recent", "Recent") : "Recent";
        let filtered = ClipFilter.filterClips(clipboardWindow.allFetchedClips, query, pinnedLabel, recentLabel);

        syncClipBoxModel(filtered);
        clipList.resetScroll();
        clipList.currentIndex = clipBoxModel.count > 0 ? 0 : -1;
    }

    function filterClips(query) {
        clipboardWindow.pendingQuery = query;
        filterDebounceTimer.restart();
    }

    Timer {
        id: filterDebounceTimer
        interval: 80
        repeat: false
        onTriggered: {
            clipboardWindow.executeClipFilter(clipboardWindow.pendingQuery);
        }
    }

    Process {
        id: clipFetcherProc
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (clipboardWindow.fetchPending) {
                    clipboardWindow.fetchPending = false;
                    clipboardWindow.clipOffset = 0;
                    clipboardWindow.hasMoreClips = true;
                    clipboardWindow.fetchNextClipPage();
                    return;
                }

                try {
                    let txt = this.text.trim();
                    if (txt.length > 0) {
                        let items = JSON.parse(txt);
                        if (items.length < clipboardWindow.clipPageSize) {
                            clipboardWindow.hasMoreClips = false;
                        }

                        if (clipboardWindow.clipOffset === 0) {
                            clipboardWindow.allFetchedClips = items;
                        } else {
                            let existingIds = {};
                            for (let i = 0; i < clipboardWindow.allFetchedClips.length; i++) {
                                existingIds[clipboardWindow.allFetchedClips[i].id] = true;
                            }
                            for (let i = 0; i < items.length; i++) {
                                if (!existingIds[items[i].id]) {
                                    clipboardWindow.allFetchedClips.push(items[i]);
                                    existingIds[items[i].id] = true;
                                }
                            }
                        }
                        clipboardWindow.clipOffset = clipboardWindow.allFetchedClips.length;
                        clipboardWindow.executeClipFilter(searchInput.text);
                    } else {
                        clipboardWindow.hasMoreClips = false;
                        if (clipboardWindow.clipOffset === 0) {
                            clipboardWindow.allFetchedClips = [];
                            clipboardWindow.executeClipFilter(searchInput.text);
                        }
                    }
                } catch(e) {
                    clipboardWindow.hasMoreClips = false;
                }
            }
        }
    }

    Process {
        id: clipActionProc
        running: false
    }

    function refreshClips() {
        clipboardWindow.clipOffset = 0;
        clipboardWindow.hasMoreClips = true;
        if (clipFetcherProc.running) {
            clipboardWindow.fetchPending = true;
            return;
        }
        fetchNextClipPage();
    }

    function fetchNextClipPage() {
        if (clipFetcherProc.running || !clipboardWindow.hasMoreClips) return;
        let qsDir = (typeof Caching !== "undefined" && Caching.qsDir) ? Caching.qsDir : "";
        let cacheDir = (typeof Caching !== "undefined" && Caching.getCacheDir) ? Caching.getCacheDir("clipboard") : "";
        clipFetcherProc.command = ["python3", qsDir + "/features/clipboard/clip_fetcher.py", clipboardWindow.clipOffset.toString(), clipboardWindow.clipPageSize.toString(), cacheDir];
        clipFetcherProc.running = true;
    }

    function copyClip(id, isPinned) {
        if (!/^[0-9a-fA-F]+$/.test(String(id))) return;
        if (typeof Sounds !== "undefined") Sounds.playSfx("system/quick_click.wav");
        const qsDir = (typeof Caching !== "undefined" && Caching.qsDir) ? Caching.qsDir : "";
        const cacheDir = (typeof Caching !== "undefined" && Caching.getCacheDir) ? Caching.getCacheDir("clipboard") : "";
        if (isPinned) {
            Quickshell.execDetached(["bash", "-c", 'cliphist decode "$1" | wl-copy && (sleep 0.15; NEW_ID=$(cliphist list | head -n 1 | awk "{print \\$1}"); python3 "$2" pin "$NEW_ID" "$3") &', "_", id, qsDir + "/features/clipboard/clip_fetcher.py", cacheDir]);
        } else {
            Quickshell.execDetached(["bash", "-c", 'cliphist decode "$1" | wl-copy', "_", id]);
        }
        closeClipboard();
    }

    function pinClip(id, index) {
        clipActionProc.command = ["python3", Caching.qsDir + "/features/clipboard/clip_fetcher.py", "pin", id.toString(), Caching.getCacheDir("clipboard")];
        clipActionProc.running = true;
        for (let i = 0; i < clipboardWindow.allFetchedClips.length; i++) {
            if (clipboardWindow.allFetchedClips[i].id.toString() === id.toString()) {
                clipboardWindow.allFetchedClips[i].pinned = !clipboardWindow.allFetchedClips[i].pinned;
                break;
            }
        }
        clipboardWindow.executeClipFilter(searchInput.text);
    }

    function deleteClip(id, index) {
        clipActionProc.command = ["python3", Caching.qsDir + "/features/clipboard/clip_fetcher.py", "delete", id.toString(), Caching.getCacheDir("clipboard")];
        clipActionProc.running = true;
        clipboardWindow.allFetchedClips = clipboardWindow.allFetchedClips.filter(item => item.id.toString() !== id.toString());
        clipBoxModel.remove(index);
    }

    function clearAllClips() {
        clipboardWindow.allFetchedClips = [];
        clipBoxModel.clear();
        clipList.resetScroll();
        clipActionProc.command = ["python3", Caching.qsDir + "/features/clipboard/clip_fetcher.py", "wipe", Caching.getCacheDir("clipboard")];
        clipActionProc.running = true;
    }

    Timer {
        id: clearFinishTimer
        interval: 300
        repeat: false
        onTriggered: {
            clipboardWindow.clearAllClips();
            clipboardWindow.isClearingClips = false;
        }
    }

    function animateClear() {
        if (clipboardWindow.isClearingClips || clipBoxModel.count === 0) return;
        clipboardWindow.isClearingClips = true;

        let lv = clipList.listView;
        let visibleDelegates = [];
        for (let i = 0; i < lv.contentItem.children.length; i++) {
            let child = lv.contentItem.children[i];
            if (child && typeof child.triggerClearSlide === "function") {
                if (child.y + child.height >= lv.contentY && child.y <= lv.contentY + lv.height) {
                    visibleDelegates.push(child);
                }
            }
        }

        visibleDelegates.sort((a, b) => a.y - b.y);

        if (visibleDelegates.length === 0) {
            clipboardWindow.clearAllClips();
            clipboardWindow.isClearingClips = false;
            return;
        }

        let step = 50;
        let totalTime = 0;
        for (let i = 0; i < visibleDelegates.length; i++) {
            let d = i * step;
            visibleDelegates[i].triggerClearSlide(d);
            totalTime = d + 220;
        }

        clearFinishTimer.interval = totalTime + 40;
        clearFinishTimer.start();
    }

    function activateIndex(index) {
        if (index < 0 || index >= clipBoxModel.count) return;
        let item = clipBoxModel.get(index);
        if (!item) return;
        copyClip(item.id, item.pinned);
    }

    Item {
        id: topBarHole

        property int barThickness: 48
        property string bp: clipboardWindow.barPosition
        property bool activeBar: !clipboardWindow.isBarEffectivelyHidden

        x: {
            if (!activeBar) return 0;
            if (bp === "left") return 0;
            if (bp === "right") return clipboardWindow.width - barThickness;
            return 0;
        }

        y: {
            if (!activeBar) return 0;
            if (bp === "top") return 0;
            if (bp === "bottom") return clipboardWindow.height - barThickness;
            return 0;
        }

        width: {
            if (!activeBar) return 0;
            if (bp === "left" || bp === "right") return barThickness;
            return clipboardWindow.width;
        }

        height: {
            if (!activeBar) return 0;
            if (bp === "top" || bp === "bottom") return barThickness;
            return clipboardWindow.height;
        }
    }

    Timer {
        id: focusTimer
        interval: 30
        repeat: false
        onTriggered: {
            clipboardWindow.grabInputFocus();
        }
    }

    Timer {
        id: focusRetryTimer
        interval: 120
        repeat: false
        onTriggered: {
            clipboardWindow.grabInputFocus();
        }
    }

    Timer {
        id: focusFinalTimer
        interval: 250
        repeat: false
        onTriggered: {
            clipboardWindow.grabInputFocus();
        }
    }

    Timer {
        id: keyboardNavTimer
        interval: 500
        repeat: false
        onTriggered: {
            clipboardWindow.isKeyboardNav = false;
        }
    }

    function handleOpened() {
        searchInput.clear();
        filterDebounceTimer.stop();
        if (clipboardWindow.isDirty || clipboardWindow.allFetchedClips.length === 0) {
            clipboardWindow.isDirty = false;
            refreshClips();
        } else {
            executeClipFilter("");
        }
        clipboardWindow.grabInputFocus();
        focusTimer.restart();
        focusRetryTimer.restart();
        focusFinalTimer.restart();
    }

    onIsVisibleChanged: {
        if (isVisible) {
            clipboardWindow.handleOpened();
        } else {
            clipList.resetScroll();
            clipboardWindow.expandedClipId = "";
            filterDebounceTimer.stop();
            focusTimer.stop();
            focusRetryTimer.stop();
            focusFinalTimer.stop();
            keyboardNavTimer.stop();
        }
    }

    Component.onCompleted: {
        Qt.callLater(() => { clipboardWindow._ready = true; });
        if (clipboardWindow.isVisible) Qt.callLater(clipboardWindow.handleOpened);
    }

    MouseArea {
        anchors.fill: parent
        enabled: clipboardWindow.isVisible
        onClicked: closeClipboard()
    }

    Item {
        id: container

        MouseArea {
            anchors.fill: parent
        }

        property real animProgress: clipboardWindow.isVisible ? 1.0 : 0.0
        Behavior on animProgress {
            NumberAnimation {
                duration: clipboardWindow.isVisible ? 300 : 200
                easing.type: Easing.OutCubic
            }
        }

        property real dynamicCornerRadius: Math.max(0, Math.min(clipboardWindow.outerCornerRadius, (clipboardWindow.isSideAttached ? width : height)))

        x: {
            if (clipboardWindow.attachEdge === "left") return 0;
            if (clipboardWindow.attachEdge === "right") return clipboardWindow.width - width;
            return Math.floor((clipboardWindow.width - width) / 2);
        }
        y: {
            if (clipboardWindow.attachEdge === "top") return 0;
            if (clipboardWindow.attachEdge === "bottom") return clipboardWindow.height - height;
            return Math.floor((clipboardWindow.height - height) / 2);
        }
        width: clipboardWindow.isSideAttached
               ? (clipboardWindow.baseLauncherWidth * animProgress)
               : clipboardWindow.baseLauncherWidth
        height: !clipboardWindow.isSideAttached
                ? (clipboardWindow.animatedLauncherHeight * animProgress)
                : clipboardWindow.animatedLauncherHeight

        opacity: (clipboardWindow.isVisible || animProgress > 0.001) ? 1.0 : 0.0

        ShaderEffect {
            visible: !materialGlass.active && container.dynamicCornerRadius > 0.5
            x: {
                if (clipboardWindow.attachEdge === "left") return 0;
                if (clipboardWindow.attachEdge === "right") return parent.width - container.dynamicCornerRadius;
                return -container.dynamicCornerRadius;
            }
            y: {
                if (clipboardWindow.attachEdge === "bottom") return parent.height - container.dynamicCornerRadius;
                if (clipboardWindow.attachEdge === "left" || clipboardWindow.attachEdge === "right") return -container.dynamicCornerRadius;
                return 0;
            }
            width: container.dynamicCornerRadius
            height: container.dynamicCornerRadius
            property vector2d itemSize: Qt.vector2d(width, height)
            property real cornerIndex: {
                if (clipboardWindow.attachEdge === "bottom") return 3.0;
                if (clipboardWindow.attachEdge === "left") return 2.0;
                if (clipboardWindow.attachEdge === "right") return 3.0;
                return 1.0;
            }
            property color color: ThemeBackend.base
            fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/ui/corner_cutout.frag.qsb"
        }

        ShaderEffect {
            visible: !materialGlass.active && container.dynamicCornerRadius > 0.5
            x: {
                if (clipboardWindow.attachEdge === "left") return 0;
                if (clipboardWindow.attachEdge === "right") return parent.width - container.dynamicCornerRadius;
                return parent.width;
            }
            y: {
                if (clipboardWindow.attachEdge === "bottom") return parent.height - container.dynamicCornerRadius;
                if (clipboardWindow.attachEdge === "left" || clipboardWindow.attachEdge === "right") return parent.height;
                return 0;
            }
            width: container.dynamicCornerRadius
            height: container.dynamicCornerRadius
            property vector2d itemSize: Qt.vector2d(width, height)
            property real cornerIndex: {
                if (clipboardWindow.attachEdge === "bottom") return 2.0;
                if (clipboardWindow.attachEdge === "left") return 0.0;
                if (clipboardWindow.attachEdge === "right") return 1.0;
                return 0.0;
            }
            property color color: ThemeBackend.base
            fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/ui/corner_cutout.frag.qsb"
        }
        GlassFillets {
            card: bgCard
            filletRadius: container.dynamicCornerRadius
            filletDir: Qt.vector2d(clipboardWindow.attachEdge === "left" ? -1 : (clipboardWindow.attachEdge === "right" ? 1 : 0), clipboardWindow.attachEdge === "top" ? -1 : (clipboardWindow.attachEdge === "bottom" ? 1 : 0))
        }

        Rectangle {
            id: bgCard
            anchors.fill: parent
            radius: clipboardWindow.cornerRadius
            color: materialGlass.active ? "transparent" : ThemeBackend.base
            WallpaperBlur {
                id: materialGlass
                anchors.fill: parent
                radius: parent.radius
                topLeftRadius: (clipboardWindow.attachEdge === "top" || clipboardWindow.attachEdge === "left") ? 0 : parent.radius
                topRightRadius: (clipboardWindow.attachEdge === "top" || clipboardWindow.attachEdge === "right") ? 0 : parent.radius
                bottomLeftRadius: (clipboardWindow.attachEdge === "bottom" || clipboardWindow.attachEdge === "left") ? 0 : parent.radius
                bottomRightRadius: (clipboardWindow.attachEdge === "bottom" || clipboardWindow.attachEdge === "right") ? 0 : parent.radius
            }
            border.width: 0
            border.color: "transparent"
            clip: true

            Rectangle {
                visible: clipboardWindow.attachEdge === "top" && container.dynamicCornerRadius > 0.5
                x: 0
                y: 0
                width: container.dynamicCornerRadius
                height: container.dynamicCornerRadius
                color: materialGlass.active ? "transparent" : ThemeBackend.base
            }

            Rectangle {
                visible: clipboardWindow.attachEdge === "top" && container.dynamicCornerRadius > 0.5
                x: parent.width - container.dynamicCornerRadius
                y: 0
                width: container.dynamicCornerRadius
                height: container.dynamicCornerRadius
                color: materialGlass.active ? "transparent" : ThemeBackend.base
            }

            Rectangle {
                visible: clipboardWindow.attachEdge === "bottom" && container.dynamicCornerRadius > 0.5
                x: 0
                y: parent.height - container.dynamicCornerRadius
                width: container.dynamicCornerRadius
                height: container.dynamicCornerRadius
                color: materialGlass.active ? "transparent" : ThemeBackend.base
            }

            Rectangle {
                visible: clipboardWindow.attachEdge === "bottom" && container.dynamicCornerRadius > 0.5
                x: parent.width - container.dynamicCornerRadius
                y: parent.height - container.dynamicCornerRadius
                width: container.dynamicCornerRadius
                height: container.dynamicCornerRadius
                color: materialGlass.active ? "transparent" : ThemeBackend.base
            }

            Rectangle {
                visible: clipboardWindow.attachEdge === "left" && container.dynamicCornerRadius > 0.5
                x: 0
                y: 0
                width: container.dynamicCornerRadius
                height: container.dynamicCornerRadius
                color: materialGlass.active ? "transparent" : ThemeBackend.base
            }

            Rectangle {
                visible: clipboardWindow.attachEdge === "left" && container.dynamicCornerRadius > 0.5
                x: 0
                y: parent.height - container.dynamicCornerRadius
                width: container.dynamicCornerRadius
                height: container.dynamicCornerRadius
                color: materialGlass.active ? "transparent" : ThemeBackend.base
            }

            Rectangle {
                visible: clipboardWindow.attachEdge === "right" && container.dynamicCornerRadius > 0.5
                x: parent.width - container.dynamicCornerRadius
                y: 0
                width: container.dynamicCornerRadius
                height: container.dynamicCornerRadius
                color: materialGlass.active ? "transparent" : ThemeBackend.base
            }

            Rectangle {
                visible: clipboardWindow.attachEdge === "right" && container.dynamicCornerRadius > 0.5
                x: parent.width - container.dynamicCornerRadius
                y: parent.height - container.dynamicCornerRadius
                width: container.dynamicCornerRadius
                height: container.dynamicCornerRadius
                color: materialGlass.active ? "transparent" : ThemeBackend.base
            }

            Item {
                id: contentContainer
                x: clipboardWindow.attachEdge === "right" ? (parent.width - width - clipboardWindow.s(14)) : clipboardWindow.s(14)
                y: clipboardWindow.s(14)
                width: clipboardWindow.baseLauncherWidth - (clipboardWindow.s(14) * 2)
                height: Math.max(0, parent.height - (clipboardWindow.s(14) * 2))

                readonly property bool isSearchAtBottom: clipboardWindow.attachEdge === "bottom"

                RowLayout {
                    id: searchRow
                    z: 10
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: contentContainer.isSearchAtBottom ? (parent.height - height) : 0
                    height: clipboardWindow.s(36)
                    spacing: clipboardWindow.s(8)

                    Input {
                        id: searchInput
                        focus: true
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredHeight: clipboardWindow.s(36)

                        baseColor: ThemeBackend.surface0
                        accentColor: ThemeBackend.mauve
                        textColor: ThemeBackend.text
                        subTextColor: ThemeBackend.subtext0
                        borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
                        cornerRadius: Math.min(ThemeBackend.borderRadius, clipboardWindow.s(10))
                        fontPixelSize: clipboardWindow.s(12)
                        charSpacing: 1

                        placeholderText: typeof I18n !== "undefined" ? I18n.t("clipboard.search", "Search clipboard") : "Search clipboard"
                        showClearButton: true

                        onHasFocusChanged: {
                            if (!searchInput.hasFocus && clipboardWindow.isVisible) {
                                clipList.focusList();
                            }
                        }

                        onTextEdited: function(newText) {
                            filterClips(newText);
                        }
                        onCleared: filterClips("")

                        Keys.onDownPressed: function(event) {
                            clipboardWindow.isKeyboardNav = true;
                            keyboardNavTimer.restart();
                            if (clipList.currentIndex < clipBoxModel.count - 1) {
                                clipList.currentIndex++;
                            }
                            event.accepted = true;
                        }
                        Keys.onUpPressed: function(event) {
                            clipboardWindow.isKeyboardNav = true;
                            keyboardNavTimer.restart();
                            if (clipList.currentIndex > 0) {
                                clipList.currentIndex--;
                            }
                            event.accepted = true;
                        }
                        Keys.onTabPressed: function(event) {
                            clipboardWindow.toggleExpandCurrent();
                            event.accepted = true;
                        }
                        Keys.onBacktabPressed: function(event) {
                            clipboardWindow.toggleExpandCurrent();
                            event.accepted = true;
                        }
                        Keys.onReturnPressed: function(event) {
                            activateIndex(clipList.currentIndex);
                            event.accepted = true;
                        }
                        Keys.onDeletePressed: function(event) {
                            if (clipList.currentIndex >= 0 && clipList.currentIndex < clipBoxModel.count) {
                                let item = clipBoxModel.get(clipList.currentIndex);
                                if (item) {
                                    deleteClip(item.id, clipList.currentIndex);
                                }
                            }
                            event.accepted = true;
                        }
                        Keys.onEscapePressed: function(event) {
                            closeClipboard();
                            event.accepted = true;
                        }
                    }

                    ClickButton {
                        id: clearBtn
                        enabled: !clipboardWindow.isClearingClips && clipBoxModel.count > 0
                        Layout.preferredWidth: clipboardWindow.s(80)
                        Layout.preferredHeight: clipboardWindow.s(36)
                        horizontalPadding: clipboardWindow.s(10)
                        cornerRadius: Math.min(ThemeBackend.borderRadius, clipboardWindow.s(10))
                        buttonText: typeof I18n !== "undefined" ? (I18n.t("clipboard.clear") || "Clear") : "Clear"
                        textFontSize: clipboardWindow.s(11)
                        buttonIcon: "󰆴"
                        iconFontSize: clipboardWindow.s(14)
                        accentColor: ThemeBackend.surface0
                        textColor: ThemeBackend.text
                        visible: true

                        onTriggered: {
                            clipboardWindow.animateClear();
                        }
                    }
                }

                ClipboardList {
                    id: clipList
                    z: 1
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: contentContainer.isSearchAtBottom ? 0 : (searchRow.height + clipboardWindow.s(10))
                    height: Math.max(0, parent.height - searchRow.height - clipboardWindow.s(10))
                    hostWin: clipboardWindow
                    clipModel: clipBoxModel
                    searchInputItem: searchInput
                    dragCoordItem: container
                    fetcherRunning: clipFetcherProc.running
                }
            }
        }
    }
}
