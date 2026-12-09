import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "../../"
import "pages" as Pages
import "../launcher" as Launcher
import "smartweather" as SmartWeather
import "../network" as Network
import "../network/orbit" as Orbit
import "../widgets"
import "../../ui"
import "../../ui/expressive"
import "../media" as Media
import "../night" as NightLooks
import "../../ui/warning"
import "."

// Edit module: a full-screen editor for what the left edge panel holds (its look is Edit panel: features/night/LookEditor). A header at the top (the only Done), the Sidebar card at
// the left (PanelEditorRail: every module in the sidebar's order, then the ones put away; move up/down, star the page
// the panel opens on, show or put away) and, beside it, the picked module's styles: a large live preview of one in
// front, the ones before and after it half showing above and below, smaller and faint; the wheel or a swipe brings
// the next one forward, a click on the front one picks it. With Dashboard, Smart or Minimal chosen for Weather, Gargantua for
// Network, Smart for System, or any Music style, the pencil beside the preview opens that style's editor: the
// Sidebar card slides away to the left, the preview rises to the middle of the screen and its bar comes down above
// it (SceneEditor, SmartWeatherEditor, MinimalWeatherEditor, SmartSystemEditor, GargantuaEditor, MusicStyleEditor); its Done or Esc puts
// everything back. Every change is saved at once; Done or Esc closes the editor and reopens the panel.
PanelWindow {
    id: win
    color: "transparent"
    screen: Quickshell.screens.find(s => s.name === PanelLayout.editScreen) || Quickshell.screens[0]

    WlrLayershell.namespace: "qs-panel-editor"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }

    function s(v) { return Scaler.s(v); }

    // ---------- picking a style, with a warning for the heavy ones (reusables/warning/WarningDialog) ----------
    // Bubble (System): a plain warning. Gargantua (Network): Before → After (the two style cards), Cancel goes back.
    property var styleWarn: null        // { module, prev } while a change warning is open
    property var styleShots: []         // the two card pictures, kept while the warning shows them
    Timer { id: shotWait; interval: 50; property var go: null; onTriggered: { const f = go; go = null; if (f) f(); } }
    function pickStyle(moduleId, styleId) {
        const prev = PanelLayout.style(moduleId);
        if (prev === styleId) return;
        if (moduleId === "system" && styleId === "bubble") {
            PanelLayout.setStyle(moduleId, styleId);
            styleWarning.show({ text: "Bubble draws a live view of everything running, so it uses more of your computer than Graphs: extra RAM and some CPU while the System page is open. Nothing runs once the page is closed." });
        } else if (moduleId === "network" && styleId === "gargantua") {
            const text = "Gargantua draws a live black hole, so it uses more of your computer than Classic: extra RAM and some GPU while the Network page is open. Nothing runs once the page is closed.";
            const item = id => { for (let i = 0; i < previewRep.count; i++) { const it = previewRep.itemAt(i); if (it && it.modelData.id === id) return it; } return null; };
            const pa = item(prev), pb = item(styleId);
            const done = (before, after) => {
                if (pa) pa.holdDrawn = false;
                PanelLayout.setStyle(moduleId, styleId);
                win.styleWarn = { module: moduleId, prev: prev };
                styleWarning.show({ text: text, before: before, after: after });
            };
            // the two cards as pictures; if either cannot be taken, the warning shows without them
            const shoot = () => {
                if (!pa || !pb || !pa.card.grabToImage(ra => { if (!pb.card.grabToImage(rb => { win.styleShots = [ra, rb]; done(ra.url, rb.url); })) done("", ""); })) done("", "");
            };
            // a card far from the front is hidden and comes out blank: draw it (unseen) for a few frames first
            if (pa && !pa.visible) { pa.holdDrawn = true; shotWait.go = shoot; shotWait.restart(); }
            else shoot();
        } else {
            PanelLayout.setStyle(moduleId, styleId);
        }
    }

    property string styleModule: ""       // the module whose styles are shown at the right ("" = none)

    // ---------- the style editor: the Weather scene, or a Music style ----------
    property bool sceneEdit: false        // the big preview and its card are out
    property real sceneT: 0               // 0: the preview in its place at the right, 1: in the middle
    property rect sceneFrom: Qt.rect(0, 0, 1, 1)
    property string sceneKind: "weather"  // weather (Dashboard), smart (Smart Weather), gargantua (Network), or a Music style: original, m3, m5, minimal
    readonly property bool sceneMusic: ["original", "m3", "m5", "minimal"].indexOf(sceneKind) >= 0

    // the design size of what is previewed: the panel's pages, or the Music window
    function designOf(moduleId) { return moduleId === "music" ? Qt.size(625, 565) : Qt.size(565, 525); }
    readonly property size sceneDesign: designOf(sceneMusic ? "music" : "weather")
    function openScene(frame, kind) {
        if (sceneEdit) return;
        const p = frame.mapToItem(root, 0, 0);
        sceneFrom = Qt.rect(p.x, p.y, frame.width, frame.height);
        sceneKind = kind || "weather";
        if (sceneKind === "weather") sceneCard.mode = "adjust";
        if (sceneKind === "smart") smartCard.reset();
        if (sceneKind === "minimalWeather") minimalCard.reset();
        if (sceneKind === "horizonWeather") horizonCard.reset();
        sceneEdit = true;
        sceneClose.stop();
        sceneOpen.restart();
    }
    function closeScene() { if (sceneEdit && !sceneClose.running) { sceneOpen.stop(); sceneClose.restart(); } }
    NumberAnimation { id: sceneOpen; target: win; property: "sceneT"; to: 1; duration: 560; easing.type: Easing.OutCubic }
    SequentialAnimation {
        id: sceneClose
        NumberAnimation { target: win; property: "sceneT"; to: 0; duration: 420; easing.type: Easing.InOutCubic }
        ScriptAction { script: win.sceneEdit = false }
    }
    property real shown: 0
    Component.onCompleted: {
        // open on the starred module's styles (or the first module that has styles)
        const withStyles = PanelLayout.order.concat(PanelLayout.stored).filter(id => !!PanelLayout.modules[id].styles);
        styleModule = withStyles.indexOf(PanelLayout.star) !== -1 ? PanelLayout.star : (withStyles[0] || "");
        fadeIn.restart();
    }
    NumberAnimation { id: fadeIn; target: win; property: "shown"; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
    SequentialAnimation {
        id: fadeOut
        NumberAnimation { target: win; property: "shown"; to: 0; duration: 200; easing.type: Easing.InCubic }
        ScriptAction { script: PanelLayout.endEdit() }
    }
    function done() { if (!fadeOut.running) fadeOut.restart(); }

    Item {
        id: root
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: {
            if (win.sceneEdit) { win.closeScene(); return; }
            win.done();
        }

        // pointer-free scrim behind everything
        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(ThemeBackend.scrimColor, ThemeBackend.isLightTheme ? 0.56 : 0.78)
            opacity: win.shown
        }

        StudioHeader {
            anchors.horizontalCenter: parent.horizontalCenter
            y: win.s(20)
            z: 20
            shown: win.shown * (1 - win.sceneT)
            icon: "󰀻"
            title: "Edit module"
            subtitle: ""
            onDone: win.done()
        }
        Item {
            id: stage
            anchors.fill: parent
            opacity: win.shown
            transform: Translate { y: (1 - win.shown) * win.s(16) }

            // the whole group (sidebar card, then the style cards) sits in the middle; it moves on a spring when
            // a module with wider pages (Music) is picked
            readonly property real railW: win.s(372)
            readonly property real gap: win.s(56)
            readonly property real pencilRoom: win.s(48)
            ExSpring { id: groupX; token: "spatialDefault"; target: Math.max(win.s(24), (stage.width - stage.railW - stage.gap - previews.width - stage.pencilRoom) / 2) }

            PanelEditorRail {
                id: rail
                x: groupX.value
                y: win.s(92) + Math.max(0, (stage.height - win.s(92) - win.s(32) - height) / 2)
                width: stage.railW
                opacity: 1 - win.sceneT
                enabled: !win.sceneEdit
                transform: Translate { x: -(rail.x + rail.width + win.s(40)) * win.sceneT }
                selected: win.styleModule
                onSelect: id => win.styleModule = id
                onWarn: text => warn.show(text)
            }

            // Style: a large live preview of one of the chosen module's styles in the middle of the right edge, the size two
            // of them would share the column at; the styles before and after it half show above and below it, smaller
            // and faint, and the wheel or a swipe over it brings the next one forward (as the sidebar steps)
            Item {
                id: previews
                visible: win.styleModule !== ""
                opacity: 1 - win.sceneT
                enabled: !win.sceneEdit
                x: rail.x + rail.width + stage.gap
                anchors.top: parent.top; anchors.topMargin: win.s(92)
                width: win.s(win.designOf(win.styleModule).width) * k
                height: parent.height - win.s(92) - win.s(32)
                readonly property var styles: win.styleModule !== "" ? PanelLayout.modules[win.styleModule].styles : []
                readonly property int count: 2
                // the one in front (it starts on the style in use), and where the stack is on its way to it
                property int at: 0
                property real pos: at
                property bool jump: false                         // a module just picked: no slide to its style
                Behavior on pos { enabled: !previews.jump; SpringAnimation { spring: ExMotion.qtSpring("spatialDefault"); damping: ExMotion.qtDamping("spatialDefault"); epsilon: 0.002 } }
                readonly property real shrink: 0.22               // how much smaller the half-showing neighbours are
                Connections {
                    target: win
                    function onStyleModuleChanged() {
                        const i = previews.styles.findIndex(x => x.id === PanelLayout.style(win.styleModule));
                        previews.jump = true;
                        previews.at = Math.max(0, i);
                        previews.jump = false;
                    }
                }
                function step(dir) {
                    const next = Math.max(0, Math.min(styles.length - 1, at + dir));
                    if (next === at) return;
                    at = next;
                    Sounds.playSfx("guide/barconfig/out.wav", 0.4);
                }
                // the sidebar's way (BlankPanel's sideWheel): a wheel click is one step; a touchpad swipe counts once,
                // however long it runs
                property real wheelAcc: 0
                Timer { id: swipeIdle; property bool locked: false; interval: 220; onTriggered: { locked = false; previews.wheelAcc = 0; } }
                WheelHandler {
                    orientation: Qt.Vertical
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: (e) => {
                        const d = e.angleDelta.y;
                        if (d === 0) return;
                        if (!swipeIdle.running && Math.abs(d) % 120 === 0) { previews.step(d < 0 ? 1 : -1); return; }
                        if (Math.abs(d) >= 120) return;
                        const locked = swipeIdle.locked;
                        swipeIdle.restart();
                        if (locked) return;
                        previews.wheelAcc += d;
                        if (Math.abs(previews.wheelAcc) < 120) return;
                        previews.step(previews.wheelAcc < 0 ? 1 : -1);
                        previews.wheelAcc = 0;
                        swipeIdle.locked = true;
                    }
                }
                readonly property real spacing: win.s(14)
                readonly property real label: win.s(26)
                readonly property size design: win.designOf(win.styleModule)
                // the previews' scale: all of them fit the column
                readonly property real k: (height - (count - 1) * spacing - label * count) / count / win.s(design.height)
                readonly property real cardH: win.s(design.height) * k + label

            Repeater {
                id: previewRep
                model: previews.styles
                Item {
                    id: preview
                    required property var modelData
                    required property int index
                    property alias card: frame
                    property bool holdDrawn: false     // kept drawn (still unseen) while the warning takes its picture
                    readonly property bool chosen: PanelLayout.style(win.styleModule) === modelData.id
                    readonly property real k: previews.k
                    // where it is: 0 in front, -1 just before it (half showing above), 1 just after (half showing below);
                    // further ones fade away
                    readonly property real rel: index - previews.pos
                    readonly property real near: Math.min(1, Math.abs(rel))
                    readonly property bool front: Math.abs(rel) < 0.5
                    readonly property real frameH: win.s(previews.design.height) * k
                    // a neighbour's middle sits on the front card's edge (below it, past the front's name)
                    readonly property real reach: rel > 0 ? frameH / 2 + previews.label : frameH / 2 + win.s(10)
                    z: -Math.abs(rel)
                    y: (previews.height - frameH) / 2 + Math.sign(rel) * (reach * near + win.s(40) * Math.max(0, Math.abs(rel) - 1))
                    width: win.s(previews.design.width) * k
                    height: previews.cardH
                    // slides in from the right edge, one after the other, each time a module is picked
                    property real enter: 0
                    opacity: enter * (1 - 0.65 * near) * Math.max(0, Math.min(1, 2 - Math.abs(rel)))
                    visible: opacity > 0.01 || holdDrawn
                    enabled: Math.abs(rel) < 1.35
                    property real hoverK: pvMa.containsMouse ? 1.018 : 1
                    Behavior on hoverK { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                    transform: [
                        Scale { origin.x: preview.width / 2; origin.y: preview.frameH / 2
                                xScale: (1 - previews.shrink * preview.near) * preview.hoverK; yScale: xScale },
                        Translate { x: (1 - preview.enter) * win.s(60) }
                    ]
                    SequentialAnimation {
                        running: true
                        PauseAnimation { duration: 60 + preview.index * 90 }
                        NumberAnimation { target: preview; property: "enter"; to: 1; duration: 460; easing.type: Easing.OutCubic }
                    }
                    // a soft glow round the style in use
                    Rectangle {
                        anchors.fill: frame; anchors.margins: -win.s(6)
                        radius: ThemeBackend.clampedBorderRadius + win.s(6)
                        color: Qt.alpha(ThemeBackend.mauve, 0.14)
                        opacity: preview.chosen ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 220 } }
                    }
                    ClippingRectangle {
                        id: frame
                        width: parent.width; height: win.s(previews.design.height) * preview.k
                        radius: ThemeBackend.clampedBorderRadius
                        color: ThemeBackend.base
                        Loader {
                            width: win.s(previews.design.width); height: win.s(previews.design.height)
                            scale: preview.k
                            transformOrigin: Item.TopLeft
                            enabled: false
                            active: win.styleModule !== ""
                            readonly property Component style: ({ graphs: graphsPreview, rings: ringsPreview, hero: heroPreview, slide: slidePreview, horizon: horizonPreview,
                                               classic: win.styleModule === "network" ? networkClassicPreview
                                                      : win.styleModule === "timer" ? timerClassicPreview
                                                      : win.styleModule === "launcher" ? launcherClassicPreview
                                                      : win.styleModule === "wallpaper" ? wallpaperClassicPreview
                                                      : weatherClassicPreview,
                                               dashboard: weatherDashboardPreview,
                                               smart: win.styleModule === "system" ? systemSmartPreview : weatherSmartPreview,
                                               minimal: win.styleModule === "weather" ? weatherMinimalPreview : win.styleModule === "music" ? musicMinimalPreview : systemMinimalPreview,
                                               radar: networkRadarPreview, gargantua: networkGargantuaPreview,
                                               original: musicOriginalPreview, m3: musicM3Preview, m5: musicM5Preview,
                                               bubble: bubblePreview })[preview.modelData.id]
                            // every card is the style itself, moving; all of it goes when Edit module closes
                            sourceComponent: style
                        }
                        Rectangle {
                            anchors.fill: parent; radius: frame.radius; color: "transparent"
                            border.width: preview.chosen ? 2 : (pvMa.containsMouse ? 1 : 0)
                            border.color: preview.chosen ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.text, 0.3)
                        }
                    }
                    // its name, under it while it is in front
                    Row {
                        anchors.top: frame.bottom; anchors.topMargin: win.s(8)
                        spacing: win.s(7)
                        opacity: preview.front ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 160 } }
                        Text { visible: preview.chosen; text: "󰄬"; font.family: ThemeBackend.iconFont; font.pixelSize: Math.round(win.s(13)); color: ThemeBackend.mauve; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: preview.modelData.name; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(win.s(12.5)); font.bold: true
                               color: preview.chosen ? ThemeBackend.mauve : ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter }
                    }
                    // a click on a neighbour brings it forward; a click on the front one picks the style
                    MouseArea { id: pvMa; anchors.fill: frame; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!preview.front) { previews.step(preview.rel > 0 ? 1 : -1); return; }
                            Sounds.playSfx("reusables/clickbutton/click.wav");
                            win.pickStyle(win.styleModule, preview.modelData.id);
                        } }
                    // the pencil, right of the preview: the chosen Dashboard's opens the scene editor, each Music style's
                    // its own card (except Horizon)
                    IconButton {
                        visible: preview.front && ((["dashboard", "smart", "gargantua"].indexOf(preview.modelData.id) >= 0 && preview.chosen)
                                                   || (win.styleModule === "weather" && preview.modelData.id === "minimal" && preview.chosen)
                                                   || (win.styleModule === "weather" && preview.modelData.id === "horizon" && preview.chosen)
                                                   || (win.styleModule === "music" && preview.modelData.id !== "horizon"))
                        x: frame.width + win.s(8)
                        y: 0
                        size: win.s(28)
                        cornerRadius: win.s(14)
                        buttonIcon: "\u{F03EB}"
                        iconFontSize: win.s(14)
                        accentColor: ThemeBackend.surface0
                        textColor: ThemeBackend.text
                        onClicked: win.openScene(frame, win.styleModule === "music" ? preview.modelData.id
                                                       : (win.styleModule === "system" && preview.modelData.id === "smart") ? "smartSystem"
                                                       : (win.styleModule === "weather" && preview.modelData.id === "minimal") ? "minimalWeather"
                                                       : (win.styleModule === "weather" && preview.modelData.id === "horizon") ? "horizonWeather"
                                                       : (preview.modelData.id !== "dashboard" ? preview.modelData.id : "weather"))
                    }
                }
            }
            }
        }

        // ---------- the style editor: vertical left card (replacing PanelEditorRail) beside the large live preview ----------
        Item {
            id: sceneStage
            anchors.fill: parent
            visible: win.sceneEdit
            opacity: win.shown
            readonly property real cardW: stage.railW
            readonly property real gap: win.s(48)
            readonly property real padX: win.s(40)
            readonly property real padY: win.s(36)
            readonly property real availW: Math.max(win.s(260), width - cardW - gap - padX * 2)
            readonly property real availH: Math.max(win.s(260), height - padY * 2)
            readonly property real k: Math.min(1.25, availW / win.s(win.sceneDesign.width), availH / win.s(win.sceneDesign.height))
            readonly property real toW: win.s(win.sceneDesign.width) * k
            readonly property real toH: win.s(win.sceneDesign.height) * k
            readonly property real sceneGroupX: Math.max(padX, (width - cardW - gap - toW) / 2)
            readonly property real cardIn: Math.max(0, Math.min(1, (win.sceneT - 0.35) / 0.65))
            readonly property real cardX: sceneGroupX - (1 - cardIn) * win.s(28)
            readonly property real toX: sceneGroupX + cardW + gap
            readonly property real toY: (height - toH) / 2

            // a click beside the preview and the card closes the editor
            MouseArea { anchors.fill: parent; onClicked: win.closeScene() }

            Rectangle {
                id: bigFrame
                x: win.sceneFrom.x + (sceneStage.toX - win.sceneFrom.x) * win.sceneT
                y: win.sceneFrom.y + (sceneStage.toY - win.sceneFrom.y) * win.sceneT
                width: win.sceneFrom.width + (sceneStage.toW - win.sceneFrom.width) * win.sceneT
                height: win.sceneFrom.height + (sceneStage.toH - win.sceneFrom.height) * win.sceneT
                radius: ThemeBackend.clampedBorderRadius
                color: ThemeBackend.base
                clip: true
                MouseArea { anchors.fill: parent }        // clicks on the preview stay in it
                Loader {
                    id: bigPage
                    width: win.s(win.sceneDesign.width); height: win.s(win.sceneDesign.height)
                    scale: bigFrame.width / win.s(win.sceneDesign.width)
                    transformOrigin: Item.TopLeft
                    active: win.sceneEdit
                    sourceComponent: win.sceneMusic ? bigMusic : win.sceneKind === "smart" ? bigSmart
                                   : win.sceneKind === "smartSystem" ? bigSmartSystem
                                   : win.sceneKind === "minimalWeather" ? bigMinimalWeather
                                   : win.sceneKind === "horizonWeather" ? bigHorizonWeather
                                   : win.sceneKind === "gargantua" ? bigGargantua : bigWeather
                }
                Component {
                    id: bigSmartSystem
                    Pages.SystemSmart { feed: previewFeed; preview: true }
                }
                Component {
                    id: bigGargantua
                    Item {
                        Orbit.NetworkStyleShell {
                            style: "gargantua"
                            preview: true
                            width: 565; height: 525
                            scale: parent.width / 565
                            transformOrigin: Item.TopLeft
                        }
                    }
                }
                Component { id: bigWeather; WeatherPage { active: false; animate: true; dashboard: true; sceneTest: sceneCard.test } }
                Component {
                    id: bigHorizonWeather
                    // the Horizon weather page, live, at the preview time the card carries (-1 = the real hour)
                    NightLooks.HorizonModule {
                        module: "weather"
                        active: true
                        preview: true
                        previewHour: horizonCard.hour
                        previewSky: horizonCard.condition
                    }
                }
                Component {
                    id: bigMinimalWeather
                    // the bar and a click on the sky or the Earth both move between the scenes; each follows the other
                    SmartWeather.MinimalWeatherPage {
                        id: bigMinimal
                        running: true
                        cornerRadius: 0
                        testHour: minimalCard.hour
                        testCondition: minimalCard.condition
                        testWind: minimalCard.wind
                        onInSpaceChanged: minimalCard.space = inSpace
                        onGroundViewChanged: minimalCard.atmosphere = groundView === 1
                        Connections {
                            target: minimalCard
                            function onConditionPicked() { bigMinimal.animateWeatherTransition(); }
                            function onSpaceChanged() { if (minimalCard.space) bigMinimal.goSpace(); else bigMinimal.goGround(); }
                            function onAtmosphereChanged() { bigMinimal.groundView = minimalCard.atmosphere ? 1 : 0; }
                        }
                    }
                }
                Component {
                    id: bigSmart
                    SmartWeather.SmartWeatherPage {
                        running: true
                        cornerRadius: 0
                        hour: smartCard.testHour
                        liveTime: smartCard.liveTime
                        conditionOverride: smartCard.condition
                        windOverride: smartCard.wind
                        showArc: smartCard.arcOn
                        onActiveHourChanged: smartCard.liveHour = activeHour
                        onHourScrubbed: (h) => smartCard.setHour(h)
                        Connections { target: smartCard; function onConditionPicked() { bigPage.item.animateWeatherTransition(); } }
                    }
                }
                Component {
                    id: bigMusic
                    Media.MusicStylePreview {
                        appearance: win.sceneKind
                        cover: PanelLayout.music[win.sceneKind + "Cover"] || ""
                        lyricsLook: PanelLayout.music[win.sceneKind + "Lyrics"] || "classic"
                    }
                }
                // the border over the page, so its tiles do not hide it
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: "transparent"
                    border.width: 2
                    border.color: ThemeBackend.mauve
                }
            }
            // its soft glow, as round the style in use
            Rectangle {
                anchors.fill: bigFrame; anchors.margins: -win.s(6)
                z: -1
                radius: ThemeBackend.clampedBorderRadius + win.s(6)
                color: Qt.alpha(ThemeBackend.mauve, 0.14)
            }

            // the vertical style editor cards slide in from the left column (same column as PanelEditorRail)
            SceneEditor {
                id: sceneCard
                visible: win.sceneKind === "weather"
                x: sceneStage.cardX
                y: Math.max(sceneStage.padY, (sceneStage.height - height) / 2)
                width: sceneStage.cardW
                maxHeight: sceneStage.height - sceneStage.padY * 2
                opacity: sceneStage.cardIn
                enabled: win.sceneEdit && !sceneClose.running
                readonly property Item liveBox: bigPage.item && win.sceneKind === "weather" ? bigPage.item.box : null
                live: liveBox ? { hour: DateTime.now.getHours() + DateTime.now.getMinutes() / 60, dayOffset: liveBox.day,
                                  condition: liveBox.liveCondition, wind: Math.round(liveBox.liveWind) } : null
                onFinished: win.closeScene()
            }
            SmartWeatherEditor {
                id: smartCard
                visible: win.sceneKind === "smart"
                open: win.sceneEdit && visible
                x: sceneStage.cardX
                y: Math.max(sceneStage.padY, (sceneStage.height - height) / 2)
                width: sceneStage.cardW
                maxHeight: sceneStage.height - sceneStage.padY * 2
                opacity: sceneStage.cardIn
                enabled: win.sceneEdit && !sceneClose.running
                onFinished: win.closeScene()
            }
            SmartSystemEditor {
                id: smartSystemCard
                visible: win.sceneKind === "smartSystem"
                x: sceneStage.cardX
                y: Math.max(sceneStage.padY, (sceneStage.height - height) / 2)
                width: sceneStage.cardW
                maxHeight: sceneStage.height - sceneStage.padY * 2
                opacity: sceneStage.cardIn
                enabled: win.sceneEdit && !sceneClose.running
                onFinished: win.closeScene()
            }
            MinimalWeatherEditor {
                id: minimalCard
                visible: win.sceneKind === "minimalWeather"
                open: win.sceneEdit && visible
                x: sceneStage.cardX
                y: Math.max(sceneStage.padY, (sceneStage.height - height) / 2)
                width: sceneStage.cardW
                maxHeight: sceneStage.height - sceneStage.padY * 2
                opacity: sceneStage.cardIn
                enabled: win.sceneEdit && !sceneClose.running
                onFinished: win.closeScene()
            }
            HorizonWeatherEditor {
                id: horizonCard
                visible: win.sceneKind === "horizonWeather"
                open: win.sceneEdit && visible
                x: sceneStage.cardX
                y: Math.max(sceneStage.padY, (sceneStage.height - height) / 2)
                width: sceneStage.cardW
                maxHeight: sceneStage.height - sceneStage.padY * 2
                opacity: sceneStage.cardIn
                enabled: win.sceneEdit && !sceneClose.running
                onFinished: win.closeScene()
            }
            GargantuaEditor {
                id: gargantuaCard
                visible: win.sceneKind === "gargantua"
                x: sceneStage.cardX
                y: Math.max(sceneStage.padY, (sceneStage.height - height) / 2)
                width: sceneStage.cardW
                maxHeight: sceneStage.height - sceneStage.padY * 2
                opacity: sceneStage.cardIn
                enabled: win.sceneEdit && !sceneClose.running
                onFinished: win.closeScene()
            }
            MusicStyleEditor {
                id: musicCard
                visible: win.sceneMusic
                styleId: win.sceneMusic ? win.sceneKind : "original"
                x: sceneStage.cardX
                y: Math.max(sceneStage.padY, (sceneStage.height - height) / 2)
                width: sceneStage.cardW
                maxHeight: sceneStage.height - sceneStage.padY * 2
                opacity: sceneStage.cardIn
                enabled: win.sceneEdit && !sceneClose.running
                onFinished: win.closeScene()
            }
        }

        Text {
            id: warn
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: win.s(28)
            opacity: warnTimer.running ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
            font.family: ThemeBackend.fontFamily; font.pixelSize: win.s(13); font.bold: true
            color: ThemeBackend.red
            function show(msg) { text = msg; warnTimer.restart(); }
            Timer { id: warnTimer; interval: 1800 }
        }

    }

    // ---------- live previews for Style (they never take input) ----------
    Pages.SystemFeed { id: previewFeed; active: win.styleModule === "system" || win.sceneKind === "smartSystem"; detailed: active }
    Pages.PowerActions { id: previewPower }
    Component { id: graphsPreview; Pages.SystemGraphs { feed: previewFeed } }
    Component { id: ringsPreview; Pages.SystemRings { feed: previewFeed } }
    Component { id: systemSmartPreview; Pages.SystemSmart { feed: previewFeed; preview: true } }
    Component { id: systemMinimalPreview; Pages.SystemMinimal { feed: previewFeed; preview: true } }
    Component { id: bubblePreview; Pages.BubbleMonitor { preview: true } }
    Component { id: horizonPreview; NightLooks.HorizonModule { module: win.styleModule; active: true; preview: true; radius: 0 } }
    Component { id: heroPreview; Pages.UserHero { power: previewPower; screenName: PanelLayout.editScreen; uptimeText: win.uptimeText } }
    Component { id: timerClassicPreview; Pages.TimerHostPage { style: "classic" } }
    Component { id: launcherClassicPreview; Launcher.LauncherContent { active: false; autoFocus: false; night: false } }
    Component { id: wallpaperClassicPreview; Pages.WallpaperPage { active: true; panel: win } }
    Component { id: weatherClassicPreview; WeatherPage { active: false } }
    Component { id: weatherDashboardPreview; WeatherPage { active: false; dashboard: true } }
    // the Network styles: Classic drawn still with made-up data, filling the card (it runs nothing, so the Gargantua
    // warning can take its picture at once); Radar and Gargantua as previews (they move, but do not scan and take no
    // input)
    Component {
        id: networkClassicPreview
        Item { Network.NetworkClassicPreview { scale: parent.width / 565; transformOrigin: Item.TopLeft } }
    }
    Component {
        id: networkRadarPreview
        Item { Orbit.NetworkStyleShell { style: "radar"; preview: true; width: 565; height: 525; scale: parent.width / 565; transformOrigin: Item.TopLeft } }
    }
    Component {
        id: networkGargantuaPreview
        Item { Orbit.NetworkStyleShell { style: "gargantua"; preview: true; width: 565; height: 525; scale: parent.width / 565; transformOrigin: Item.TopLeft } }
    }
    // Smart & Minimal Weather previews
    Component { id: weatherSmartPreview; SmartWeather.SmartWeatherPage { running: false; liveTime: true; cornerRadius: 0
                                                                          showArc: Config.getSetting("panel.smartWeather.arc", true) !== false } }
    Component { id: weatherMinimalPreview; SmartWeather.MinimalWeatherPage { running: false; cornerRadius: 0 } }
    // the Music styles drawn as Control's Theme → Music cards draw them, with the Anserin interface's covers
    Component { id: musicOriginalPreview; Media.MusicStylePreview { appearance: "original"; cover: PanelLayout.music.originalCover || "" } }
    Component { id: musicM3Preview; Media.MusicStylePreview { appearance: "m3"; cover: PanelLayout.music.m3Cover || "" } }
    Component { id: musicM5Preview; Media.MusicStylePreview { appearance: "m5" } }
    Component { id: musicMinimalPreview; Media.MusicStylePreview { appearance: "minimal" } }
    Component { id: slidePreview; Pages.UserSlide { power: previewPower; screenName: PanelLayout.editScreen; uptimeText: win.uptimeText } }
    property string uptimeText: ""
    FileView {
        path: "/proc/uptime"
        onLoaded: {
            const sec = Math.round(parseFloat(text().split(" ")[0]) || 0);
            const d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60);
            win.uptimeText = d > 0 ? d + "d " + h + "h" : (h > 0 ? h + "h " + m + "m" : m + "m");
        }
    }

    WarningDialog {
        id: styleWarning
        anchors.fill: parent
        z: 1000
        behind: root
        onCancelled: if (win.styleWarn) PanelLayout.setStyle(win.styleWarn.module, win.styleWarn.prev)
        onClosed: { win.styleWarn = null; win.styleShots = []; root.forceActiveFocus(); }
    }
}
