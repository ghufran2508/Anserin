import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../../"
import "../../../ui/expressive"
import "../../panel"
import "."

// Music Style: Minimal ("minimal") — 1:1 faithful port of approved ws5 MusicPage.qml at exact 625 x 537 proportions:
// - Lush hero card with subtle radial/horizontal tint + 102x102 morphing album squircle with spinning vinyl ring
// - Source pill + time counter + Prev / Morphing Play-Pause (54 <-> 40) / Next + 42px gap + Wide Center-Mirrored Cava Visualizer
// - M3 Expressive Wavy Scrubber
// - Compact 30px Segmented Sub-Tab Switcher: Lyrics | Equalizer | Output (NO Dynamic EQ inside Equalizer — only in Edit mode!)
// - Compact 22px Preset Bar + Real GPU Liquid Mercury Wave 10-Band EQ (smart_eq_vfx.frag.qsb + Harp SFX)
Item {
    id: stage

    required property Item host
    property real renderScale: 1
    property real pageScale: 1

    width: 625
    height: 565

    // ---------- Live host / service bindings ----------
    readonly property var player: host.targetPlayer
    readonly property bool active: Boolean(stage.visible && host && host.active)
    readonly property bool playing: Boolean(player && player.isPlaying)
    readonly property bool isLight: ThemeBackend.isLightTheme
    readonly property bool glass: ThemeBackend.liquidGlass
    readonly property real length: player ? Math.max(0, Number(player.length || 0)) : 0
    readonly property real trackPos: Math.max(0, Number(host.currentLivePosition || 0))
    readonly property real progressFrac: length > 0 ? Math.max(0, Math.min(1, trackPos / length)) : 0

    // Sub-tabs: 0 = Lyrics, 1 = Equalizer, 2 = Output
    property int subTab: host && host.sectionIndex === 0 ? 1 : 0
    readonly property bool eqOpen: subTab === 1
    property bool presetMenuOpen: false
    property real wavePhase: 0

    onSubTabChanged: {
        presetMenuOpen = false;
        if (!host) return;
        if (subTab === 1 && host.sectionIndex !== 0) host.sectionIndex = 0;
        else if (subTab === 0 && host.sectionIndex !== 1) host.sectionIndex = 1;
    }
    Connections {
        target: stage.host
        ignoreUnknownSignals: true
        function onSectionIndexChanged() {
            if (stage.subTab === 2) return;
            const want = stage.host.sectionIndex === 0 ? 1 : 0;
            if (stage.subTab !== want) stage.subTab = want;
        }
    }

    // ThemeBackend palette (Dark / Light / Liquid Glass safe)
    readonly property color accent: ThemeBackend.mauve
    readonly property color accent2: ThemeBackend.sapphire
    readonly property color onAccent: {
        const lum = 0.2126 * accent.r + 0.7152 * accent.g + 0.0722 * accent.b;
        return lum > 0.52 ? "#0b0e14" : "#ffffff";
    }
    readonly property color accentCont: Qt.rgba(accent.r, accent.g, accent.b, isLight ? 0.18 : 0.22)
    readonly property color cardFill: glass
        ? Qt.rgba(ThemeBackend.surface0.r, ThemeBackend.surface0.g, ThemeBackend.surface0.b, isLight ? 0.56 : 0.42)
        : ThemeBackend.surface0
    readonly property color innerFill: ThemeBackend.surface1
    readonly property color hairline: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, isLight ? 0.55 : 0.48)
    readonly property color ink: ThemeBackend.text
    readonly property color inkSoft: ThemeBackend.subtext0
    readonly property color inkMuted: ThemeBackend.subtext1

    // Artwork debounce
    function fileUrl(path) { return path ? (path.startsWith("file://") || path.startsWith("http") ? path : "file://" + path) : ""; }
    function plainTitle(t) { return String(t || "").replace(/^\(\d+\)\s*/, "").replace(/\s+-\s+YouTube$/, "").trim(); }
    readonly property string liveCover: host.hasTargetPlayer ? fileUrl(host.activeArtUrl) : ""
    readonly property string songKey: player ? plainTitle(player.trackTitle) + "\n" + (player.trackArtist || "") : ""
    property string cover: ""
    property string coverSong: ""
    function takeCover() { coverHold.stop(); cover = liveCover; coverSong = songKey; }
    function weighCover() {
        if (liveCover === cover) { coverHold.stop(); return; }
        if (cover === "" || songKey !== coverSong) takeCover();
        else coverHold.restart();
    }
    onLiveCoverChanged: weighCover()
    onSongKeyChanged: weighCover()
    Timer { id: coverHold; interval: 1500; onTriggered: stage.takeCover() }

    readonly property string sourceName: player ? (player.identity || player.desktopEntry || "Media") : "Offline"
    readonly property string trackTitleText: player && player.trackTitle ? plainTitle(player.trackTitle) : I18n.t("music.nothing_playing", "Nothing playing")
    readonly property string trackSubText: {
        if (!player) return I18n.t("music.offline", "No active player");
        const a = String(player.trackArtist || "").trim();
        const b = String(player.trackAlbum || "").trim();
        return (a && b && a !== b) ? (a + "  ·  " + b) : (a || b || sourceName);
    }

    // ---------- 10-Band Liquid Mercury EQ State (matched 1:1 with MusicPopup presets) ----------
    EqAudioEngine { id: eqAudio }

    readonly property var freqLabels: ["31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    readonly property var presets: [
        { name: "Flat",    gains: [ 0,  0,  0,  0,  0,  0,  0,  0,  0,  0] },
        { name: "Bass",    gains: [ 5,  7,  5,  2,  1,  0,  0,  0,  1,  2] },
        { name: "Treble",  gains: [-2, -1,  0,  1,  2,  3,  4,  5,  6,  6] },
        { name: "Vocal",   gains: [-2, -1,  1,  3,  5,  5,  4,  2,  1,  0] },
        { name: "Pop",     gains: [ 2,  4,  2,  0,  1,  2,  4,  2,  1,  2] },
        { name: "Rock",    gains: [ 5,  4,  2, -1, -2, -1,  2,  4,  5,  6] },
        { name: "Jazz",    gains: [ 3,  3,  1,  1,  1,  1,  2,  1,  2,  3] },
        { name: "Classic", gains: [ 0,  1,  2,  2,  2,  2,  1,  2,  3,  4] }
    ]

    function readGainsFrom(obj) {
        const out = [];
        for (let i = 1; i <= 10; i++) {
            const v = obj ? Number(obj["b" + i]) : 0;
            out.push(isNaN(v) ? 0 : Math.max(-12, Math.min(12, v)));
        }
        return out;
    }

    property var eqGains:      [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var eqShown:      [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var eqLiveTarget: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var eqVel:        [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var cascadeStart: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var cascadeGoal:  [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var bandHitFired: [false, false, false, false, false, false, false, false, false, false]
    property real shaderTime: 0.0
    property real cascadeProgress: -2.0
    property real cascadeFade: 0.0
    property bool cascadeActive: false
    property real dragPulse: 0.0
    property real rippleBand: -1.0
    property real rippleAge: 1.0

    readonly property bool eqPending: Boolean(host.eqData && host.eqData.pending)
    readonly property string activePresetName: (host.eqData && host.eqData.preset) ? String(host.eqData.preset) : "Flat"
    readonly property bool customPreset: activePresetName === "Custom"
    readonly property int presetIdx: {
        for (let i = 0; i < presets.length; i++) if (presets[i].name.toLowerCase() === activePresetName.toLowerCase()) return i;
        return 0;
    }

    function syncEqFromHost(snapAll) {
        const saved = readGainsFrom(host.savedEqData || host.eqData);
        const live = readGainsFrom(host.eqData);
        eqGains = live;
        if (!cascadeActive) {
            eqLiveTarget = saved;
            if (snapAll) {
                eqShown = saved.slice();
                eqVel = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
            }
        }
    }

    Connections {
        target: stage.host
        ignoreUnknownSignals: true
        function onEqDataChanged() { if (!eqStage.dragging && !stage.cascadeActive) stage.syncEqFromHost(false); }
        function onSavedEqDataChanged() { if (!stage.cascadeActive) stage.syncEqFromHost(false); }
    }

    Component.onCompleted: { takeCover(); syncEqFromHost(true); }

    function launchCascade(fromGains, toGains) {
        cascadeAnim.stop();
        cascadeStart = fromGains.slice();
        cascadeGoal = toGains.slice();
        eqGains = toGains.slice();
        bandHitFired = [false, false, false, false, false, false, false, false, false, false];
        cascadeFade = 0.0;
        cascadeProgress = -1.0;
        cascadeActive = true;
        eqAudio.playSweepBed();
        cascadeAnim.restart();
    }

    function pickPreset(p) {
        if (!host.manualEqEnabled) return;
        const preset = (typeof p === "number")
            ? presets[(p + presets.length) % presets.length]
            : p;
        if (!preset || !preset.gains) return;
        launchCascade(eqShown.slice(), preset.gains.slice());
        host.applyPresetOptimistically(preset.name);
    }

    function saveEq() {
        if (!host.manualEqEnabled || !eqPending) return;
        launchCascade(eqShown.slice(), eqGains.slice());
        host.applyPendingEq();
    }

    SequentialAnimation {
        id: cascadeAnim
        NumberAnimation { target: stage; property: "cascadeProgress"; from: -1.0; to: 10.0; duration: 650; easing.type: Easing.OutSine }
        PauseAnimation  { duration: 150 }
        NumberAnimation { target: stage; property: "cascadeFade"; from: 0.0; to: 1.0; duration: 800; easing.type: Easing.OutQuad }
        ScriptAction {
            script: {
                stage.cascadeActive = false;
                stage.cascadeProgress = -2.0;
                stage.cascadeFade = 0.0;
                stage.eqLiveTarget = stage.cascadeGoal.slice();
            }
        }
    }

    // Unified 60fps loop (runs ONLY while visible & active with motion needed)
    FrameAnimation {
        running: stage.active && (stage.playing || stage.eqOpen || stage.cascadeActive)
        onTriggered: {
            const dt = Math.min(0.033, Math.max(0.004, frameTime));
            if (stage.playing) {
                stage.wavePhase += dt * 3.4;
                waveCanvas.requestPaint();
            }
            if (!stage.eqOpen) return;

            stage.shaderTime += dt * (stage.playing ? 1.0 : 0.35);
            if (stage.cascadeActive) {
                let hit = false;
                const nl = stage.eqLiveTarget.slice();
                const nv = stage.eqVel.slice();
                const nf = stage.bandHitFired.slice();
                for (let i = 0; i < 10; i++) {
                    if (!nf[i] && stage.cascadeProgress >= i) {
                        nf[i] = true;
                        const d = stage.cascadeGoal[i] - stage.cascadeStart[i];
                        const dir = d > 0.25 ? 1 : (d < -0.25 ? -1 : 0);
                        nl[i] = stage.cascadeGoal[i];
                        if (dir !== 0) {
                            nv[i] += dir * (18.0 + Math.abs(d) * 4.6);
                            stage.rippleBand = i;
                            stage.rippleAge = 0.01;
                        }
                        eqAudio.playBand(i, dir);
                        hit = true;
                    }
                }
                if (hit) { stage.bandHitFired = nf; stage.eqLiveTarget = nl; stage.eqVel = nv; }
            }

            let changed = false;
            const ns = stage.eqShown.slice();
            const nv2 = stage.eqVel.slice();
            for (let i = 0; i < 10; i++) {
                const diff = stage.eqLiveTarget[i] - ns[i];
                if (Math.abs(diff) > 0.003 || Math.abs(nv2[i]) > 0.003) {
                    nv2[i] += (diff * 220.0 - nv2[i] * 15.0) * dt;
                    ns[i] += nv2[i] * dt;
                    changed = true;
                } else if (ns[i] !== stage.eqLiveTarget[i]) {
                    ns[i] = stage.eqLiveTarget[i]; nv2[i] = 0; changed = true;
                }
            }
            if (changed) { stage.eqShown = ns; stage.eqVel = nv2; }
            stage.dragPulse += ((eqStage.dragging ? 1.0 : 0.0) - stage.dragPulse) * Math.min(1.0, dt * 10.0);
            if (stage.rippleBand >= 0) {
                stage.rippleAge += dt * 1.45;
                if (stage.rippleAge >= 1.0) stage.rippleBand = -1.0;
            }
        }
    }

    // ── Ambient Radial Aurora Stage Background ──
    Rectangle {
        anchors.fill: parent
        radius: Math.min(ThemeBackend.clampedBorderRadius, 22)
        color: stage.glass ? "transparent" : ThemeBackend.base
        clip: true

        Canvas {
            id: auroraCvs
            anchors.fill: parent
            readonly property var _k: [stage.accent.toString(), stage.accent2.toString(), stage.isLight, width, height]
            on_KChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                const drawOrb = (cx, cy, r, col, a) => {
                    const g = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
                    g.addColorStop(0.0, Qt.rgba(col.r, col.g, col.b, a));
                    g.addColorStop(0.55, Qt.rgba(col.r, col.g, col.b, a * 0.28));
                    g.addColorStop(1.0, "transparent");
                    ctx.fillStyle = g;
                    ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.fill();
                };
                drawOrb(width * 0.16, height * 0.16, 280, stage.accent,  stage.isLight ? 0.18 : 0.22);
                drawOrb(width * 0.86, height * 0.82, 260, stage.accent2, stage.isLight ? 0.16 : 0.18);
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            // ── 1. HERO PLAYER CARD (Exact 196px ws5 design!) ──
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 196
                radius: 22
                color: stage.cardFill
                border.width: 1
                border.color: stage.hairline
                clip: true

                // Subtle horizontal accent wash across hero card
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0;  color: Qt.rgba(stage.accent.r, stage.accent.g, stage.accent.b, stage.isLight ? 0.12 : 0.24) }
                        GradientStop { position: 0.65; color: Qt.rgba(stage.accent2.r, stage.accent2.g, stage.accent2.b, stage.isLight ? 0.06 : 0.12) }
                        GradientStop { position: 1.0;  color: "transparent" }
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 11

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 14

                        // 102x102 Album Art Squircle with spinning vinyl indicator ring
                        Rectangle {
                            Layout.preferredWidth: 102
                            Layout.preferredHeight: 102
                            radius: stage.playing ? 25 : 16
                            Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                            clip: true
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Qt.rgba(stage.accent.r, stage.accent.g, stage.accent.b, 0.36) }
                                GradientStop { position: 1.0; color: Qt.rgba(stage.accent2.r, stage.accent2.g, stage.accent2.b, 0.28) }
                            }
                            border.width: 1
                            border.color: Qt.rgba(stage.accent.r, stage.accent.g, stage.accent.b, 0.35)

                            Image {
                                anchors.fill: parent
                                source: stage.cover
                                fillMode: Image.PreserveAspectCrop
                                visible: status === Image.Ready
                                smooth: true
                            }

                            // Subtle spinning vinyl ring when no cover art is loaded
                            Rectangle {
                                visible: stage.cover === ""
                                anchors.centerIn: parent
                                width: 74; height: 74; radius: 37
                                color: "transparent"
                                border.width: 1.5; border.color: Qt.rgba(1, 1, 1, 0.18)
                                rotation: stage.wavePhase * 12
                                Rectangle { x: parent.width - 13; y: parent.height / 2 - 3; width: 6; height: 6; radius: 3; color: stage.accent }
                            }
                            Rectangle {
                                visible: stage.cover === ""
                                anchors.centerIn: parent
                                width: 32; height: 32; radius: 16
                                color: Qt.rgba(ThemeBackend.base.r, ThemeBackend.base.g, ThemeBackend.base.b, 0.85)
                                Text { anchors.centerIn: parent; text: "󰎈"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: stage.accent }
                            }
                        }

                        // Track Info + Transport + Wide Visualizer (exact 42px breathing gap after Next!)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3

                            RowLayout {
                                Layout.fillWidth: true
                                Rectangle {
                                    Layout.preferredHeight: 20; Layout.preferredWidth: srcLbl.implicitWidth + 14; radius: 10
                                    color: Qt.rgba(stage.accent.r, stage.accent.g, stage.accent.b, 0.16)
                                    Text { id: srcLbl; anchors.centerIn: parent; text: "●  MPRIS · " + stage.sourceName; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.DemiBold; color: stage.accent }
                                }
                                Item { Layout.fillWidth: true }
                                Text { text: host.formatTime(stage.trackPos) + " / " + host.formatTime(stage.length); font.family: ThemeBackend.fontFamily; font.pixelSize: 10; color: stage.inkMuted }
                            }

                            Text { text: stage.trackTitleText; font.family: ThemeBackend.fontFamily; font.pixelSize: 19; font.weight: Font.Bold; color: stage.ink; elide: Text.ElideRight; Layout.fillWidth: true }
                            Text { text: stage.trackSubText; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; color: stage.inkSoft; elide: Text.ElideRight; Layout.fillWidth: true }

                            Item { Layout.preferredHeight: 4 }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                // Prev
                                Rectangle {
                                    Layout.preferredWidth: 32; Layout.preferredHeight: 32; radius: prevMa.pressed ? 9 : 16
                                    Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                                    color: prevMa.containsMouse ? ThemeBackend.surface2 : stage.innerFill
                                    Text { anchors.centerIn: parent; text: "󰒮"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: stage.ink }
                                    MouseArea {
                                        id: prevMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: if (stage.player && stage.player.canGoPrevious) { Sounds.playSfx("reusables/iconbutton/click.wav"); stage.player.previous(); }
                                    }
                                }

                                // Morphing Play/Pause (54px squircle playing <-> 40px pill paused!)
                                Rectangle {
                                    property real playW: stage.playing ? 54 : 40
                                    Behavior on playW { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                                    Layout.preferredWidth: playW
                                    Layout.preferredHeight: 34
                                    radius: stage.playing ? 11 : 17
                                    Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                                    color: stage.accent
                                    scale: playMa.pressed ? 0.90 : 1.0
                                    Behavior on scale { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }

                                    Text { anchors.centerIn: parent; text: stage.playing ? "󰏤" : "󰐊"; font.family: ThemeBackend.iconFont; font.pixelSize: 17; color: stage.onAccent }
                                    MouseArea {
                                        id: playMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: if (stage.player) {
                                            Sounds.playSfx(stage.playing ? "reusables/toggle/sfx.wav" : "reusables/switch/sfx.wav");
                                            MprisController.togglePlaying(stage.player);
                                            waveCanvas.requestPaint();
                                        }
                                    }
                                }

                                // Next '>'
                                Rectangle {
                                    Layout.preferredWidth: 32; Layout.preferredHeight: 32; radius: nextMa.pressed ? 9 : 16
                                    Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                                    color: nextMa.containsMouse ? ThemeBackend.surface2 : stage.innerFill
                                    Text { anchors.centerIn: parent; text: "󰒭"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: stage.ink }
                                    MouseArea {
                                        id: nextMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: if (stage.player && stage.player.canGoNext) { Sounds.playSfx("reusables/iconbutton/click.wav"); stage.player.next(); }
                                    }
                                }

                                // Exact ~50px breathing gap after Next '>' button
                                Item { Layout.preferredWidth: 42 }

                                // Wide Center-Mirrored Cava Spectrum Visualizer (click to switch Bars <-> Wave)
                                MinimalMusicVisualizer {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 36
                                    active: stage.active
                                    playing: stage.playing
                                    accentColor: stage.accent
                                    secondaryColor: stage.accent2
                                }
                            }
                        }
                    }

                    // M3 Expressive Wavy Scrubber
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 22

                        Canvas {
                            id: waveCanvas
                            anchors.fill: parent
                            property real amp: (stage.playing && !scrubMa.pressed) ? 3.4 : 0.0
                            Behavior on amp { SpringAnimation { spring: 8; damping: 0.55 } }
                            readonly property real frac: stage.progressFrac
                            onAmpChanged: requestPaint()
                            onFracChanged: requestPaint()
                            onWidthChanged: requestPaint()
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                const mid = height * 0.5;
                                const split = Math.max(8, Math.min(width - 8, width * stage.progressFrac));

                                ctx.strokeStyle = Qt.rgba(stage.inkMuted.r, stage.inkMuted.g, stage.inkMuted.b, 0.35);
                                ctx.lineWidth = 2.8; ctx.lineCap = "round";
                                ctx.beginPath(); ctx.moveTo(split + 6, mid); ctx.lineTo(width - 4, mid); ctx.stroke();

                                ctx.strokeStyle = stage.accent; ctx.lineWidth = 3.0;
                                ctx.beginPath();
                                for (let x = 4; x <= split - 4; x += 2) {
                                    const y = mid + Math.sin(x * 0.16 - stage.wavePhase) * amp;
                                    if (x === 4) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                                }
                                ctx.stroke();

                                ctx.fillStyle = stage.accent;
                                ctx.beginPath(); ctx.roundedRect(split - 2.5, mid - 7.5, 5, 15, 2.5, 2.5); ctx.fill();
                            }
                        }

                        MouseArea {
                            id: scrubMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            function seekAt(mx) {
                                if (stage.length <= 0) return;
                                host.seekTo(Math.max(0, Math.min(1, mx / Math.max(1, width))) * stage.length);
                            }
                            onPressed: (m) => { Sounds.playSfx("reusables/draggable/tick.wav", 0.5); seekAt(m.x); waveCanvas.requestPaint(); }
                            onPositionChanged: (m) => { if (pressed) { seekAt(m.x); waveCanvas.requestPaint(); } }
                        }
                    }
                }
            }

            // ── 2. COMPACT 30px SEGMENTED SUB-TAB SWITCHER: Lyrics | Equalizer | Output ──
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 30
                radius: 15
                color: stage.cardFill
                border.width: 1
                border.color: stage.hairline

                Rectangle {
                    y: 2.5
                    width: (parent.width - 5) / 3
                    height: parent.height - 5
                    radius: 12.5
                    x: 2.5 + stage.subTab * width
                    Behavior on x { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                    color: stage.accentCont
                }

                Row {
                    anchors.fill: parent; anchors.margins: 2.5
                    Repeater {
                        model: [
                            { icon: "󰲸", label: "Lyrics" },
                            { icon: "󰺢", label: "Equalizer" },
                            { icon: "󰓃", label: "Output" }
                        ]
                        Item {
                            required property var modelData
                            required property int index
                            width: parent.width / 3; height: parent.height
                            Row {
                                anchors.centerIn: parent; spacing: 5
                                Text { text: modelData.icon; font.family: ThemeBackend.iconFont; font.pixelSize: 12; color: stage.subTab === index ? stage.accent : stage.inkMuted }
                                Text { text: modelData.label; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: stage.subTab === index ? Font.Bold : Font.Medium; color: stage.subTab === index ? stage.ink : stage.inkSoft }
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (stage.subTab !== index) {
                                        Sounds.playSfx("reusables/clickbutton/click.wav", 0.7);
                                        stage.subTab = index;
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ── 3. SUB-TAB CONTENT AREA ──
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 20
                color: stage.cardFill
                border.width: 1
                border.color: stage.hairline
                clip: true

                // Tab 0: Synced Lyrics
                Item {
                    anchors.fill: parent; anchors.margins: 16
                    opacity: stage.subTab === 0 ? 1 : 0; visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 180 } }

                    ListView {
                        id: lyricsList
                        anchors.fill: parent; anchors.bottomMargin: 34
                        clip: true; spacing: 10
                        model: Lyrics.hasLyrics ? Lyrics.lyrics : []
                        highlightMoveDuration: 340
                        currentIndex: Lyrics.currentIndex

                        delegate: Text {
                            required property var modelData
                            required property int index
                            width: lyricsList.width
                            readonly property bool isCur: index === Lyrics.currentIndex
                            text: modelData.text || ""
                            wrapMode: Text.WordWrap
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: isCur ? 18 : 13
                            font.weight: isCur ? Font.Bold : Font.Medium
                            color: isCur ? stage.accent : Qt.rgba(stage.inkSoft.r, stage.inkSoft.g, stage.inkSoft.b, Math.abs(index - Lyrics.currentIndex) === 1 ? 0.74 : 0.40)
                            scale: isCur ? 1.0 : 0.96
                            transformOrigin: Item.Left
                            Behavior on scale { SpringAnimation { spring: ExMotion.qtSpring("spatialDefault"); damping: ExMotion.qtDamping("spatialDefault") } }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: if (modelData.time !== undefined) {
                                    Sounds.playSfx("reusables/clickbutton/click.wav", 0.5);
                                    host.seekTo(Math.max(0, Number(modelData.time) - (Lyrics.lead || 0)));
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !Lyrics.hasLyrics
                        text: Lyrics.loading ? "Searching synced lyrics…" : "No synced lyrics found"
                        font.family: ThemeBackend.fontFamily; font.pixelSize: 13; color: stage.inkSoft
                    }

                    Rectangle {
                        anchors.right: parent.right; anchors.bottom: parent.bottom
                        height: 26; width: selLyrRow.implicitWidth + 16; radius: 13
                        color: stage.accentCont
                        Row {
                            id: selLyrRow; anchors.centerIn: parent; spacing: 5
                            Text { text: "󰈔"; font.family: ThemeBackend.iconFont; font.pixelSize: 12; color: stage.accent }
                            Text { text: "Load Lyrics"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold; color: stage.accent }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { Sounds.playSfx("reusables/clickbutton/click.wav"); host.openLyricsPicker(); }
                        }
                    }
                }

                // Tab 1: Equalizer (Compact 22px Preset Bar + Real GPU Liquid Mercury Wave — NO Dynamic EQ button here!)
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 12; spacing: 6
                    opacity: stage.subTab === 1 ? 1 : 0; visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 180 } }

                    RowLayout {
                        Layout.fillWidth: true; spacing: 4
                        Repeater {
                            model: stage.presets
                            Rectangle {
                                required property var modelData
                                readonly property bool sel: !stage.customPreset && stage.activePresetName.toLowerCase() === modelData.name.toLowerCase() && host.manualEqEnabled
                                Layout.preferredHeight: 22; Layout.fillWidth: true; radius: 11
                                opacity: host.manualEqEnabled ? 1.0 : 0.45
                                color: sel ? stage.accent : stage.innerFill
                                Text {
                                    anchors.centerIn: parent; text: modelData.name
                                    font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.DemiBold
                                    color: sel ? stage.onAccent : stage.inkSoft
                                }
                                MouseArea {
                                    anchors.fill: parent; enabled: host.manualEqEnabled; cursorShape: Qt.PointingHandCursor
                                    onClicked: stage.pickPreset(modelData)
                                }
                            }
                        }

                        // Apply button appears only when pending custom changes exist
                        Rectangle {
                            visible: stage.eqPending && host.manualEqEnabled
                            Layout.preferredHeight: 22; Layout.preferredWidth: 48; radius: 11; color: stage.accent
                            Text { anchors.centerIn: parent; text: "Apply"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: stage.onAccent }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: stage.saveEq() }
                        }

                        // Subtle read-only badge if Dynamic EQ was turned on in Edit Panel
                        Rectangle {
                            visible: AudioProcessor.dynamicEq
                            Layout.preferredHeight: 22; Layout.preferredWidth: dynTag.implicitWidth + 14; radius: 11; color: stage.accentCont
                            Text { id: dynTag; anchors.centerIn: parent; text: "Dynamic EQ"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: stage.accent }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        SmartMusicEqStage {
                            id: eqStage
                            anchors.fill: parent
                            stageRef: stage
                        }
                    }
                }

                // Tab 2: Output Device Picker
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 14; spacing: 8
                    opacity: stage.subTab === 2 ? 1 : 0; visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 180 } }

                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        clip: true; spacing: 8
                        model: Audio.outputs || []
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isCur: Boolean(Audio.defaultSink && modelData && Audio.defaultSink.id === modelData.id)
                            width: ListView.view.width; height: 50
                            radius: isCur ? 15 : 11
                            Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                            color: isCur ? stage.accentCont : stage.innerFill
                            border.width: isCur ? 1 : 0
                            border.color: Qt.rgba(stage.accent.r, stage.accent.g, stage.accent.b, 0.5)

                            RowLayout {
                                anchors.fill: parent; anchors.margins: 11; spacing: 11
                                Text { text: isCur ? "󰕾" : "󰓃"; font.family: ThemeBackend.iconFont; font.pixelSize: 17; color: isCur ? stage.accent : stage.inkSoft }
                                Text {
                                    text: modelData ? (modelData.description || modelData.nickname || modelData.name || "Output") : "Output"
                                    font.family: ThemeBackend.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold
                                    color: stage.ink; elide: Text.ElideRight; Layout.fillWidth: true
                                }
                                Text { visible: isCur; text: "󰄬"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: stage.accent }
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { Sounds.playSfx("reusables/clickbutton/click.wav"); Audio.setDefaultOutput(modelData); }
                            }
                        }
                    }
                }
            }
        }
    }
}
