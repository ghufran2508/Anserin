import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import "../../../"
import "../../../ui"
import "../../../ui/guide"

Item {
    id: wpPreviewContainer
    property var tabRoot: null
    property var rootObj: null
    property var wallpaperDirRowItem: null
    property var flickItem: null

    objectName: "theme-wallpaper-preview"

    function s(v) { return rootObj ? rootObj.s(v) : Scaler.s(v); }

    property real highlightFlash: 0.0
    property int handledHighlightToken: -1
    readonly property real toolWidth: Math.min(s(144), width * .24)
    readonly property real toolHeight: s(41)
    readonly property real toolGap: s(44)
    property real hoverScale: orbitMouse.containsMouse ? 1.04 : 1
    property real bumpScale: 1
    property real clickFlash: 0

    Behavior on hoverScale {
        enabled: wpPreviewContainer.tabRoot ? (wpPreviewContainer.tabRoot.visible && wpPreviewContainer.tabRoot.orbitOverview) : false
        NumberAnimation { duration: 250; easing.type: Easing.OutQuint }
    }
    SequentialAnimation {
        id: wallpaperClick
        objectName: "theme-orbit-wallpaper-click"
        NumberAnimation { target: wpPreviewContainer; property: "bumpScale"; from: 1; to: 1.15; duration: 200; easing.type: Easing.OutBack }
        ScriptAction { script: { if (wpPreviewContainer.tabRoot && wpPreviewContainer.tabRoot.visible && wpPreviewContainer.tabRoot.orbitOverview) wpPreviewContainer.tabRoot.orbitTool = 0; } }
    }
    NumberAnimation {
        id: wallpaperFlash
        target: wpPreviewContainer; property: "clickFlash"
        from: .6; to: 0; duration: 500; easing.type: Easing.OutExpo
    }

    function resolveTabInfo() {
        let p = wpPreviewContainer.parent;
        let targetTabIdx = -1;
        let targetSubTabIdx = -1;
        while (p) {
            if (targetSubTabIdx === -1 && p.subTabIndex !== undefined) targetSubTabIdx = p.subTabIndex;
            if (targetTabIdx === -1 && p.tabIndex !== undefined) targetTabIdx = p.tabIndex;
            p = p.parent;
        }
        let r = wpPreviewContainer.rootObj;
        let tab = "";
        let subtab = "";
        if (r && r.tabsModel && targetTabIdx >= 0 && targetTabIdx < r.tabsModel.length) {
            let tModel = r.tabsModel[targetTabIdx];
            tab = tModel.key || tModel.id || "";
            if (tModel.subtabs && targetSubTabIdx >= 0 && targetSubTabIdx < tModel.subtabs.length) {
                subtab = tModel.subtabs[targetSubTabIdx].key || tModel.subtabs[targetSubTabIdx].id || "";
            }
        }
        return { tab: tab, subtab: subtab };
    }

    function registerWithSearch() {
        let r = wpPreviewContainer.rootObj;
        if (!r || typeof r.registerSearchItem !== "function") return;
        let info = resolveTabInfo();
        r.registerSearchItem({
            id: "wallpaper",
            title: I18n.t("guide.theme.wallpaper.select") || "Wallpaper",
            desc: I18n.t("guide.theme.wallpaper.desc") || "Select and preview current wallpaper",
            description: I18n.t("guide.theme.wallpaper.desc") || "Select and preview current wallpaper",
            tab: info.tab,
            subtab: info.subtab,
            icon: "󰸉",
            keywords: "wallpaper background image video select screen current desktop",
            target: wpPreviewContainer.wallpaperDirRowItem,
            unavailable: false
        });
    }

    function unregisterFromSearch() {
        let r = wpPreviewContainer.rootObj;
        if (!r || typeof r.unregisterSearchItem !== "function") return;
        r.unregisterSearchItem("wallpaper");
    }

    function ensureVisibleInFlickable() {
        let p = wpPreviewContainer.parent;
        let flick = null;
        while (p) {
            if (p.contentY !== undefined && p.contentHeight !== undefined) {
                flick = p;
                break;
            }
            p = p.parent;
        }
        if (flick) {
            let targetPos = wpPreviewContainer.mapToItem(flick.contentItem, 0, 0);
            if (targetPos) {
                let viewTop = flick.contentY;
                let viewBottom = flick.contentY + flick.height;
                if (targetPos.y < viewTop || targetPos.y + wpPreviewContainer.height > viewBottom) {
                    flick.contentY = Math.max(0, Math.min(targetPos.y - flick.height / 2 + wpPreviewContainer.height / 2, flick.contentHeight - flick.height));
                }
            }
        }
    }

    function triggerHighlightAnimation() {
        highlightAnimation.restart();
        wpPreviewContainer.ensureVisibleInFlickable();
        ensureVisibleTimer.restart();
    }

    function checkHighlight() {
        let r = wpPreviewContainer.rootObj;
        if (!r) return;
        if (r.highlightToken === wpPreviewContainer.handledHighlightToken) return;
        if (r.highlightedSettingId && (r.highlightedSettingId === "wallpaper" || r.highlightedSettingId === "wallpaper_preview")) {
            wpPreviewContainer.handledHighlightToken = r.highlightToken;
            r.highlightedSettingId = "";
            if (wpPreviewContainer.tabRoot && wpPreviewContainer.tabRoot.orbit) {
                wpPreviewContainer.tabRoot.orbitTool = 0;
            } else highlightDelayTimer.restart();
        }
    }

    Connections {
        target: wpPreviewContainer.rootObj
        ignoreUnknownSignals: true
        function onHighlightTokenChanged() {
            wpPreviewContainer.checkHighlight();
        }
    }

    onVisibleChanged: {
        searchRegTimer.restart();
        if (visible) {
            wpPreviewContainer.checkHighlight();
        } else {
            wallpaperClick.stop();
            wallpaperFlash.stop();
            bumpScale = 1;
            clickFlash = 0;
        }
    }

    Timer { id: searchRegTimer; interval: 10; repeat: false; onTriggered: wpPreviewContainer.registerWithSearch() }
    Timer { id: ensureVisibleTimer; interval: 320; repeat: false; onTriggered: wpPreviewContainer.ensureVisibleInFlickable() }
    Timer { id: highlightDelayTimer; interval: 80; repeat: false; onTriggered: wpPreviewContainer.triggerHighlightAnimation() }

    SequentialAnimation {
        id: highlightAnimation
        PropertyAction { target: wpPreviewContainer; property: "highlightFlash"; value: 0.0 }
        NumberAnimation { target: wpPreviewContainer; property: "highlightFlash"; from: 0.0; to: 1.0; duration: 400; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 1500 }
        NumberAnimation { target: wpPreviewContainer; property: "highlightFlash"; from: 1.0; to: 0.0; duration: 900; easing.type: Easing.InOutSine }
    }

    Component.onCompleted: {
        searchRegTimer.restart();
        checkHighlight();
    }

    Component.onDestruction: unregisterFromSearch()

    OrbitSignals {
        id: signals
        objectName: "theme-orbit-signals"
        visible: wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbit : false
        anchors.fill: parent
        active: wpPreviewContainer.tabRoot ? (wpPreviewContainer.tabRoot.visible && wpPreviewContainer.tabRoot.orbitOverview) : false
        style: wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbitConnectionStyle : ""
        networkStyle: (wpPreviewContainer.tabRoot && wpPreviewContainer.tabRoot.themeSettings && wpPreviewContainer.tabRoot.themeSettings.orbitRingStyle === "wifi") ? "wifi" : "original"
        signalColor: orbitMouse.containsMouse ? ThemeBackend.red : (wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbitActiveColor : ThemeBackend.mauve)
        circleX: orbitRing.x; circleY: orbitRing.y
        diameter: orbitRing.width
        targets: [Qt.rect(lockButton.x,lockButton.y,lockButton.width,lockButton.height),Qt.rect(musicButton.x,musicButton.y,musicButton.width,musicButton.height),Qt.rect(generalButton.x,generalButton.y,generalButton.width,generalButton.height),Qt.rect(themeButton.x,themeButton.y,themeButton.width,themeButton.height)]
        unit: wpPreviewContainer.s(1)
    }

    Rectangle {
        objectName: "theme-orbit-wallpaper-glow"
        visible: wpPreviewContainer.tabRoot ? (wpPreviewContainer.tabRoot.orbit && wpPreviewContainer.tabRoot.visible && wpPreviewContainer.tabRoot.orbitOverview) : false
        x: orbitRing.x - (width - orbitRing.width) / 2
        y: orbitRing.y - (height - orbitRing.height) / 2
        width: orbitRing.width + wpPreviewContainer.s(30); height: width
        radius: width / 2
        color: orbitMouse.containsMouse ? ThemeBackend.red : (wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbitActiveColor : ThemeBackend.mauve)
        opacity: signals.coreProgress * (orbitMouse.containsMouse ? .45 : .15)
        property real pulseScale: 1
        scale: pulseScale * wpPreviewContainer.bumpScale * signals.coreScale
        Behavior on color { ColorAnimation { duration: 200 } }
        Behavior on opacity { NumberAnimation { duration: 300 } }
        SequentialAnimation on pulseScale {
            objectName: "theme-orbit-wallpaper-glow-animation"
            loops: Animation.Infinite
            running: wpPreviewContainer.tabRoot ? (wpPreviewContainer.tabRoot.visible && wpPreviewContainer.tabRoot.orbitOverview) : false
            NumberAnimation { to: 1.1; duration: 2000; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 2000; easing.type: Easing.InOutSine }
        }
    }

    Rectangle {
        objectName: "theme-orbit-wallpaper-pulse"
        visible: wpPreviewContainer.tabRoot ? (wpPreviewContainer.tabRoot.orbit && wpPreviewContainer.tabRoot.visible && wpPreviewContainer.tabRoot.orbitOverview) : false
        x: orbitRing.x - (width - orbitRing.width) / 2
        y: orbitRing.y - (height - orbitRing.height) / 2
        width: orbitRing.width + wpPreviewContainer.s(12); height: width
        radius: width / 2
        color: "transparent"
        border.width: wpPreviewContainer.s(2)
        border.color: orbitMouse.containsMouse ? ThemeBackend.red : (wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbitActiveColor : ThemeBackend.mauve)
        opacity: signals.coreProgress * (.3 + Math.sin(signals.lightningTime * 2.5) * .15)
        scale: signals.coreScale * (1.02 + Math.cos(signals.lightningTime * 3) * .02)
    }

    Rectangle {
        id: orbitRing
        z: 1
        objectName: "theme-orbit-ring"
        visible: wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbit : false
        x: (parent.width - width) / 2
        y: (parent.height - height) / 2
        width: Math.max(wpPreviewContainer.s(80), Math.min(wpPreviewContainer.s(280), parent.width - 2 * (wpPreviewContainer.toolWidth + wpPreviewContainer.toolGap + wpPreviewContainer.s(8)), parent.height - 2 * (wpPreviewContainer.toolHeight + wpPreviewContainer.toolGap + wpPreviewContainer.s(8))))
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbitBorderColor : ThemeBackend.surface2
        opacity: signals.coreProgress
        scale: wpPreviewContainer.hoverScale * wpPreviewContainer.bumpScale * signals.borderScale * signals.coreScale
    }

    ClickButton {
        id: lockButton
        objectName: "theme-orbit-lockscreen"
        visible: wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbit : false
        opacity: signals.connectionOpacity
        scale: signals.buttonScale
        width: wpPreviewContainer.toolWidth; height: wpPreviewContainer.toolHeight
        x: (wpPreviewContainer.width - width) / 2
        y: orbitRing.y - wpPreviewContainer.toolGap - height
        buttonText: "Lock screen"
        readonly property rect movingRect: signals.movingTargets[0] || Qt.rect(x, y, width, height)
        transform: Translate { x: lockButton.movingRect.x - lockButton.x; y: lockButton.movingRect.y - lockButton.y }
        textFontSize: wpPreviewContainer.s(14)
        cornerRadius: ThemeBackend.clampedBorderRadius
        accentColor: ThemeBackend.surface0; textColor: ThemeBackend.text
        onClicked: { if (wpPreviewContainer.rootObj) wpPreviewContainer.rootObj.gotoTab("ThemeLockscreen"); }
    }

    ClickButton {
        id: generalButton
        objectName: "theme-orbit-general"
        visible: wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbit : false
        opacity: signals.connectionOpacity
        scale: signals.buttonScale
        width: wpPreviewContainer.toolWidth; height: wpPreviewContainer.toolHeight
        x: (wpPreviewContainer.width - width) / 2
        y: orbitRing.y + orbitRing.height + wpPreviewContainer.toolGap
        buttonText: "General"
        readonly property rect movingRect: signals.movingTargets[2] || Qt.rect(x, y, width, height)
        transform: Translate { x: generalButton.movingRect.x - generalButton.x; y: generalButton.movingRect.y - generalButton.y }
        textFontSize: wpPreviewContainer.s(14)
        cornerRadius: ThemeBackend.clampedBorderRadius
        accentColor: ThemeBackend.surface0
        textColor: ThemeBackend.text
        onClicked: {
            if (wpPreviewContainer.rootObj && typeof wpPreviewContainer.rootObj.openGeneral === "function") wpPreviewContainer.rootObj.openGeneral();
            else if (wpPreviewContainer.tabRoot) wpPreviewContainer.tabRoot.orbitTool = 1;
        }
    }

    ClickButton {
        id: musicButton
        objectName: "theme-orbit-music"
        visible: wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbit : false
        opacity: signals.connectionOpacity
        scale: signals.buttonScale
        width: wpPreviewContainer.toolWidth; height: wpPreviewContainer.toolHeight
        x: orbitRing.x + orbitRing.width + wpPreviewContainer.toolGap
        y: orbitRing.y + (orbitRing.height - height) / 2
        buttonText: "Pet"
        readonly property rect movingRect: signals.movingTargets[1] || Qt.rect(x, y, width, height)
        transform: Translate { x: musicButton.movingRect.x - musicButton.x; y: musicButton.movingRect.y - musicButton.y }
        textFontSize: wpPreviewContainer.s(14)
        cornerRadius: ThemeBackend.clampedBorderRadius
        accentColor: ThemeBackend.surface0; textColor: ThemeBackend.text
        onClicked: { if (wpPreviewContainer.rootObj) wpPreviewContainer.rootObj.gotoTab("ThemePet"); }
    }

    ClickButton {
        id: themeButton
        objectName: "theme-orbit-theme"
        visible: wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbit : false
        opacity: signals.connectionOpacity
        scale: signals.buttonScale
        width: wpPreviewContainer.toolWidth; height: wpPreviewContainer.toolHeight
        x: orbitRing.x - wpPreviewContainer.toolGap - width
        y: orbitRing.y + (orbitRing.height - height) / 2
        buttonText: "Style"
        readonly property rect movingRect: signals.movingTargets[3] || Qt.rect(x, y, width, height)
        transform: Translate { x: themeButton.movingRect.x - themeButton.x; y: themeButton.movingRect.y - themeButton.y }
        textFontSize: wpPreviewContainer.s(14)
        cornerRadius: ThemeBackend.clampedBorderRadius
        accentColor: ThemeBackend.surface0; textColor: ThemeBackend.text
        onClicked: { if (wpPreviewContainer.rootObj) wpPreviewContainer.rootObj.gotoTab("ThemeStyle"); }
    }

    Item {
        id: wpCardShell
        objectName: "theme-wallpaper-card"
        readonly property bool isOrbit: wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbit : false
        readonly property bool roundImage: isOrbit && wpPreviewContainer.tabRoot && wpPreviewContainer.tabRoot.orbitImageStyle !== "rectangle"
        readonly property real imageInset: (wpPreviewContainer.tabRoot && wpPreviewContainer.tabRoot.orbitImageStyle === "bordered") ? orbitRing.border.width + wpPreviewContainer.s(12) : 0
        x: isOrbit ? (parent.width - width) / 2 : 0
        y: isOrbit ? (parent.height - height) / 2 : 0
        width: isOrbit ? (roundImage ? orbitRing.width - 2 * imageInset : Math.min(wpPreviewContainer.s(240), orbitRing.width * .86)) : parent.width
        height: isOrbit ? (roundImage ? width : width * 156 / 240) : parent.height
        opacity: isOrbit ? signals.coreProgress : 1
        scale: isOrbit ? wpPreviewContainer.hoverScale * wpPreviewContainer.bumpScale * signals.coreScale : 1

        Rectangle {
            id: wpCardMask
            anchors.fill: parent
            radius: wpCardShell.roundImage ? width / 2 : ThemeBackend.borderRadius
            color: "black"
            visible: false
            layer.enabled: true
        }

        Item {
            id: wpCardContent
            anchors.fill: parent
            visible: false
            layer.enabled: true

            Rectangle {
                id: wpCardBg
                anchors.fill: parent
                radius: wpCardShell.roundImage ? width / 2 : ThemeBackend.borderRadius
                color: ThemeBackend.surface0
            }

            Image {
                id: wpCardImage
                objectName: "theme-orbit-fallback-image"
                z: wpCardShell.isOrbit ? 1 : 0
                anchors.fill: parent
                source: {
                    if (!wpPreviewContainer.tabRoot) return "";
                    if (wpPreviewContainer.tabRoot.orbit && !orbitMedia.failed) return "";
                    if (wpPreviewContainer.tabRoot.orbit || wpPreviewContainer.tabRoot.isWallpaperVideo) return "file://" + Caching.getCacheDir("wallpaper") + "/current_wallpaper.png?rev=" + wpPreviewContainer.tabRoot.wallpaperRevision;
                    return wpPreviewContainer.tabRoot.currentWallpaperPath ? "file://" + wpPreviewContainer.tabRoot.currentWallpaperPath : "";
                }
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
                mipmap: true
                cache: false
                visible: source !== "" && !orbitMedia.ready
            }

            Rectangle {
                visible: !wpCardShell.isOrbit
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: wpPreviewContainer.s(64)
                radius: ThemeBackend.borderRadius
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.25; color: Qt.rgba(0, 0, 0, 0.35) }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.8) }
                }
            }
        }

        MultiEffect {
            anchors.fill: parent
            source: wpCardContent
            maskEnabled: true
            maskSource: wpCardMask
        }

        Item {
            objectName: "theme-orbit-media-layer"
            anchors.fill: parent
            visible: orbitMedia.active && orbitMedia.ready
            // DPI-triggered image reloads must not destroy the effect during Qt's item walk.
            layer.enabled: orbitMedia.active
            layer.effect: MultiEffect {
                objectName: "theme-orbit-mask-effect"
                maskEnabled: true
                maskSource: wpCardMask
            }
            WallpaperMedia {
                id: orbitMedia
                objectName: "theme-orbit-media"
                anchors.fill: parent
                path: wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbitWallpaperPath : ""
                active: wpPreviewContainer.tabRoot ? (wpPreviewContainer.tabRoot.visible && wpPreviewContainer.tabRoot.orbitOverview) : false
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: wpCardShell.roundImage ? width / 2 : ThemeBackend.borderRadius
            color: ThemeBackend.mauve
            opacity: wpPreviewContainer.highlightFlash * 0.2
            visible: opacity > 0.001
            border.color: ThemeBackend.mauve
            border.width: wpPreviewContainer.highlightFlash > 0.01 ? 2 : 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
        }

        Rectangle {
            anchors.fill: parent
            radius: wpCardMask.radius
            color: "#ffffff"
            opacity: wpPreviewContainer.clickFlash
            visible: opacity > 0
        }

        IconButton {
            id: videoIndicator
            visible: (wpPreviewContainer.tabRoot && wpPreviewContainer.tabRoot.isWallpaperVideo) && !orbitMedia.ready
            anchors.centerIn: parent
            size: wpPreviewContainer.s(50)
            cornerRadius: wpPreviewContainer.s(16)
            iconFontSize: wpPreviewContainer.s(20)
            buttonIcon: "󰐊"
            accentColor: ThemeBackend.surface0
            textColor: ThemeBackend.text
            opacity: 1.0
            enabled: false
        }

        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: wpPreviewContainer.s(12)
            spacing: wpPreviewContainer.s(12)

            ClickButton {
                id: wpSelectBtn
                visible: !wpCardShell.isOrbit
                Layout.preferredHeight: wpPreviewContainer.s(32)
                cornerRadius: ThemeBackend.borderRadius
                horizontalPadding: wpPreviewContainer.s(14)
                buttonIcon: "󰸉"
                iconFontSize: wpPreviewContainer.s(15)
                buttonText: "Select wallpaper"
                textFontSize: wpPreviewContainer.s(11)
                accentColor: ThemeBackend.mauve
                textColor: ThemeBackend.base
                contentAlignment: Qt.AlignHCenter
                onClicked: {
                    Quickshell.execDetached(["bash", Caching.anserinDir + "/scripts/qs_manager.sh", "toggle", "wallpaper"]);
                }
            }

            Item { Layout.fillWidth: true }

            MouseArea {
                id: wpPathMa
                visible: !wpCardShell.isOrbit
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                implicitWidth: wpPathCol.implicitWidth
                implicitHeight: wpPathCol.implicitHeight
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (wpPreviewContainer.tabRoot && wpPreviewContainer.tabRoot.currentWallpaperPath && wpPreviewContainer.tabRoot.currentWallpaperPath !== "") {
                        FileManager.openFolder(String(wpPreviewContainer.tabRoot.currentWallpaperPath).replace(/\/[^\/]*$/, ""), false);
                    }
                }

                ColumnLayout {
                    id: wpPathCol
                    anchors.right: parent.right
                    spacing: wpPreviewContainer.s(1)

                    Text {
                        text: {
                            if (!wpPreviewContainer.tabRoot || !wpPreviewContainer.tabRoot.currentWallpaperPath) return "No Wallpaper Selected";
                            let fn = wpPreviewContainer.tabRoot.currentWallpaperPath.split("/").pop();
                            return fn || wpPreviewContainer.tabRoot.currentWallpaperPath;
                        }
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: wpPreviewContainer.s(12)
                        font.weight: Font.Bold
                        color: "#ffffff"
                        Layout.alignment: Qt.AlignRight
                        elide: Text.ElideLeft
                        Layout.maximumWidth: wpPreviewContainer.s(320)
                    }

                    Text {
                        text: (wpPreviewContainer.tabRoot && wpPreviewContainer.tabRoot.currentWallpaperPath) ? wpPreviewContainer.tabRoot.currentWallpaperPath.replace(Quickshell.env("HOME"), "~") : ""
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: wpPreviewContainer.s(10)
                        color: Qt.rgba(1, 1, 1, 0.75)
                        Layout.alignment: Qt.AlignRight
                        elide: Text.ElideLeft
                        Layout.maximumWidth: wpPreviewContainer.s(320)
                        visible: text !== ""
                    }
                }
            }
        }
    }

    MouseArea {
        id: orbitMouse
        objectName: "theme-orbit-wallpaper-open"
        visible: wpPreviewContainer.tabRoot ? wpPreviewContainer.tabRoot.orbit : false
        x: orbitRing.x; y: orbitRing.y
        width: orbitRing.width; height: orbitRing.height
        hoverEnabled: wpPreviewContainer.tabRoot ? (wpPreviewContainer.tabRoot.visible && wpPreviewContainer.tabRoot.orbitOverview) : false
        enabled: !wallpaperClick.running
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            Sounds.playSfx("reusables/clickbutton/click.wav");
            wallpaperFlash.restart();
            wallpaperClick.restart();
        }
    }
}
