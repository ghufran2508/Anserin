pragma Singleton
import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../"
import "../../ui"
import "."
import "WidgetLayoutMath.js" as LayoutMath

QtObject {
    id: registry

    readonly property var categories: [
        {id: "clock", name: "Clocks", icon: "󰥔"},
        {id: "system", name: "System", icon: "󰍛"},
        {id: "media", name: "Media", icon: "󰎈"},
        {id: "weather", name: "Weather", icon: "󰖐"},
        {id: "toy", name: "Toy", icon: "󰊗"},
        {id: "other", name: "Other", icon: "󰕮"}
    ]

    function categoryFor(id) {
        if (id === "time") return "clock";
        if (["cpu", "ram", "disk", "temp", "battery", "telemetry"].indexOf(id) >= 0) return "system";
        if (["music", "lyrics", "visualizer"].indexOf(id) >= 0) return "media";
        if (id === "timer") return "clock";
        if (id === "eyes") return "toy";
        return id === "weather" ? "weather" : "other";
    }

    readonly property var standardKeys: [
        "id", "wId", "type", "wType", "variant", "wVariant",
        "x", "y", "wX", "wY", "w", "h", "width", "height", "wWidth", "wHeight",
        "opacity", "wOpacity", "rotation", "wRotation",
        "imagePath", "wImagePath", "path",
        "stretchWidth", "wStretchWidth", "stretchHeight", "wStretchHeight",
        "offsetX", "offsetY", "anchor", "anchors", "anchorH", "anchorX", "horizontalAnchor",
        "hAnchor", "anchorHorizontal", "anchorV", "anchorY", "verticalAnchor", "vAnchor",
        "anchorVertical", "isRemoving", "wProps"
    ]

    function extractProps(obj) {
        let out = {};
        if (!obj) return out;
        for (let k in obj) {
            if (!standardKeys.includes(k) && typeof obj[k] !== "function") {
                out[k] = obj[k];
            }
        }
        return out;
    }

    property var componentCache: ({})

    property Component defaultToolbarButtonComponent: Component { WidgetToolbarButton {} }
    property Component lyricsLinesSelectorComponent: Component { WidgetLyricsLinesControl {} }
    property Component textContentInputComponent: Component { WidgetTextContentControl {} }
    property Component textFontComponent: Component { WidgetTextFontControl {} }
    property Component usageStyleSwitchComponent: Component { WidgetUsageStyleControl {} }
    property Component usageThicknessComponent: Component { WidgetUsageThicknessControl {} }
    property Component lyricsAlignmentSelectorComponent: Component { WidgetLyricsAlignControl {} }
    property Component codeBoxSelectorComponent: Component { WidgetCodeBoxControl {} }

    readonly property var usageCircleSettings: [
        {
            id: "sineWave",
            name: "Style",
            icon: String.fromCodePoint(0xF0A0),
            iconFontSize: 16,
            action: "sineWave",
            type: "custom",
            row: "top",
            variants: ["circle"],
            property: "sineWave",
            accentColor: "surface0",
            textColor: "mauve",
            component: registry.usageStyleSwitchComponent
        },
        {
            id: "lineThickness",
            name: "Thickness",
            icon: String.fromCodePoint(0xF0A0),
            iconFontSize: 16,
            action: "lineThickness",
            type: "custom",
            row: "bottom",
            variants: ["circle"],
            property: "lineThickness",
            from: 3,
            to: 16,
            stepSize: 0.5,
            accentColor: "surface0",
            textColor: "mauve",
            component: registry.usageThicknessComponent
        }
    ]

    property var types: ({
        "visualizer": {
            name: I18n.t("widgets.types.visualizer"),
            icon: String.fromCodePoint(0xF147D),
            iconOffsetX: -2,
            defaultWidth: Math.round((Quickshell.screens && Quickshell.screens.length > 0 ? Quickshell.screens[0].width : 1920) / 2),
            defaultHeight: 180,
            defaultVariant: "bars",
            variants: {
                "bars": { file: "faces/visualizer/VisualizerFace.qml", icon: "1", label: I18n.t("widgets.variants.bars") },
                "continuous": { file: "faces/visualizer/VisualizerFaceContinuous.qml", icon: "2", label: I18n.t("widgets.variants.continuous") }
            },
            additionalSettings: [
                {
                    id: "stretchWidth",
                    icon: String.fromCodePoint(0xF0293),
                    iconFontSize: 16,
                    action: "stretchWidth",
                    row: "top",
                    accentColor: "surface0",
                    textColor: "mauve"
                }
            ]
        },
        "time": {
            name: I18n.t("widgets.types.clock"),
            icon: String.fromCodePoint(0xF0954),
            defaultWidth: 250,
            iconOffsetX: 0,
            defaultHeight: 120,
            defaultVariant: "digital",
            variants: {
                "lockscreen":     { file: "faces/clock/ClockFaceLockscreen.qml", icon: "7", label: I18n.t("lock.redactor.element.clock") },
                "digital":        { file: "faces/clock/ClockFaceDigital.qml",        icon: "1", label: I18n.t("widgets.variants.digital") },
                "analog":         { file: "faces/clock/ClockFaceAnalog.qml",         icon: "2", label: I18n.t("widgets.variants.analog") },
                "minimal":        { file: "faces/clock/ClockFaceMinimal.qml",        icon: "3", label: I18n.t("widgets.variants.minimal") },
                "material":       { file: "faces/clock/ClockFaceMaterial.qml",       icon: "4", label: I18n.t("widgets.variants.material") },
                "materialAnalog": { file: "faces/clock/ClockFaceMaterialAnalog.qml", icon: "5", label: I18n.t("widgets.variants.materialAnalog") },
                "lumen":          { file: "faces/clock/ClockFaceMaterialLumen.qml",  icon: "6", label: I18n.t("widgets.variants.lumen") },
                "stretched":      { file: "faces/clock/ClockFaceStretched.qml",      icon: "8", label: "Stretched" },
                "flip":           { file: "faces/clock/ClockFaceFlip.qml",           icon: "9", label: "Flip" },
                "expressive":     { file: "faces/clock/ClockFaceExpressive.qml",     icon: "10", label: "Expressive" }
            }
        },
        "music": {
            name: I18n.t("widgets.types.music"),
            icon: String.fromCodePoint(0xF0388),
            defaultWidth: 340,
            defaultHeight: 120,
            defaultVariant: "full",
            variants: {
                "full":         { file: "faces/music/MusicFace.qml",             icon: "1", label: I18n.t("widgets.variants.full") },
                "round":        { file: "faces/music/MusicFaceRound.qml",        icon: "2", label: I18n.t("widgets.variants.round") },
                "lyrics":       { file: "faces/music/MusicFaceLyrics.qml",       icon: "3", label: I18n.t("widgets.variants.lyrics") },
                "expressive":   { file: "faces/music/MusicFaceExpressive.qml",   icon: "4", label: "Expressive" }
            },
            additionalSettings: [
                {
                    id: "lyricsAlignment",
                    name: typeof I18n !== "undefined" ? I18n.t("widgets.settings.lyricsAlignment", "Alignment") : "Alignment",
                    icon: String.fromCodePoint(0xF0765),
                    iconFontSize: 16,
                    action: "lyricsAlignment",
                    type: "custom",
                    row: "top",
                    variants: ["lyrics"],
                    property: "lyricsAlignment",
                    accentColor: "surface0",
                    textColor: "mauve",
                    component: registry.lyricsAlignmentSelectorComponent
                }
            ]
        },
        // Simple Lyrics, its own widget next to Music (it was Music's "simpleLyrics" style; old layouts are
        // moved over by migratedType). The style keeps the id "simpleLyrics" so its Lines/Alignment controls match.
        "lyrics": {
            name: typeof I18n !== "undefined" ? I18n.t("widgets.types.lyrics", "Lyrics") : "Lyrics",
            icon: String.fromCodePoint(0xF0CB8),
            defaultWidth: 340,
            defaultHeight: 120,
            defaultVariant: "simpleLyrics",
            variants: {
                "simpleLyrics": { file: "faces/music/MusicFaceLyricsSimple.qml", icon: "1", label: typeof I18n !== "undefined" ? I18n.t("widgets.variants.simpleLyrics", "Simple Lyrics") : "Simple Lyrics" },
                "code":         { file: "faces/music/MusicFaceLyricsCode.qml",   icon: "2", label: "Code" },
                "words":        { file: "faces/music/MusicFaceLyricsWords.qml",  icon: "3", label: "Words" }
            },
            additionalSettings: [
                {
                    id: "lyricsLines",
                    name: typeof I18n !== "undefined" ? I18n.t("widgets.settings.lyricsLines", "Lines") : "Lines",
                    icon: String.fromCodePoint(0xF0388),
                    iconFontSize: 16,
                    action: "lyricsLines",
                    type: "custom",
                    row: "top",
                    variant: "simpleLyrics",
                    variants: ["simpleLyrics"],
                    property: "lyricsLines",
                    from: 0,
                    to: 4,
                    stepSize: 1,
                    accentColor: "surface0",
                    textColor: "mauve",
                    component: registry.lyricsLinesSelectorComponent
                },
                {
                    id: "lyricsAlignment",
                    name: typeof I18n !== "undefined" ? I18n.t("widgets.settings.lyricsAlignment", "Alignment") : "Alignment",
                    icon: String.fromCodePoint(0xF0765),
                    iconFontSize: 16,
                    action: "lyricsAlignment",
                    type: "custom",
                    row: "top",
                    variants: ["simpleLyrics"],
                    property: "lyricsAlignment",
                    accentColor: "surface0",
                    textColor: "mauve",
                    component: registry.lyricsAlignmentSelectorComponent
                },
                {
                    // Code: the editor's box behind the code, off by default (Mo, 2026-12-05)
                    id: "codeBox",
                    name: "Box",
                    icon: String.fromCodePoint(0xF0131),
                    iconFontSize: 16,
                    action: "codeBox",
                    type: "custom",
                    row: "top",
                    variants: ["code"],
                    property: "codeBox",
                    accentColor: "surface0",
                    textColor: "mauve",
                    component: registry.codeBoxSelectorComponent
                }
            ]
        },
        "weather": {
            name: I18n.t("widgets.types.weather"),
            icon: String.fromCodePoint(0xF0590),
            iconOffsetX: 0,
            defaultWidth: 250,
            defaultHeight: 120,
            defaultVariant: "compact",
            variants: {
                "compact":    { file: "faces/weather/WeatherFaceCompact.qml",    icon: "1", label: I18n.t("widgets.variants.compact") },
                "full":       { file: "faces/weather/WeatherFaceFull.qml",       icon: "2", label: I18n.t("widgets.variants.full") },
                "round":      { file: "faces/weather/WeatherFaceRound.qml",      icon: "3", label: I18n.t("widgets.variants.round") },
                "expressive": { file: "faces/weather/WeatherFaceExpressive.qml", icon: "4", label: "Expressive" }
            }
        },
        "image": {
            name: I18n.t("widgets.types.image"),
            icon: String.fromCodePoint(0xF02E9),
            iconOffsetX: -1,
            defaultWidth: 300,
            defaultHeight: 200,
            defaultVariant: "rect",
            requiresFilePicker: true,
            variants: {
                "rect":    { file: "faces/image/ImageFaceRect.qml",    icon: "1", label: I18n.t("widgets.variants.rect") },
                "rounded": { file: "faces/image/ImageFaceRounded.qml", icon: "2", label: I18n.t("widgets.variants.rounded") },
                "round":   { file: "faces/image/ImageFaceRound.qml",   icon: "3", label: I18n.t("widgets.variants.round") }
            },
            additionalSettings: [
                {
                    id: "pickImage",
                    icon: String.fromCodePoint(0xF02E9),
                    iconFontSize: 16,
                    action: "pickImage",
                    row: "top",
                    accentColor: "surface0",
                    textColor: "mauve"
                }
            ]
        },
        "user": {
            name: I18n.t("widgets.types.user"),
            icon: String.fromCodePoint(0xF0004),
            iconOffsetX: 0,
            defaultWidth: 260,
            defaultHeight: 140,
            defaultVariant: "default",
            variants: {
                "default": { file: "faces/user/UserFace.qml", icon: "1", label: I18n.t("widgets.variants.default") }
            }
        },
        "cpu": {
            name: I18n.t("quickactions.systemusage.cpu"),
            icon: String.fromCodePoint(0xF035B),
            iconOffsetX: 0,
            defaultWidth: 180,
            defaultHeight: 130,
            defaultVariant: "default",
            variants: {
                "default": { file: "faces/usage/CpuFace.qml", icon: "1", label: I18n.t("widgets.variants.default") },
                "circle":  { file: "faces/usage/CpuFaceCircle.qml", icon: "2", label: "Circle" }
            },
            additionalSettings: registry.usageCircleSettings
        },
        "ram": {
            name: I18n.t("quickactions.systemusage.ram"),
            icon: String.fromCodePoint(0xF035C),
            iconOffsetX: 0,
            defaultWidth: 180,
            defaultHeight: 130,
            defaultVariant: "default",
            variants: {
                "default": { file: "faces/usage/RamFace.qml", icon: "1", label: I18n.t("widgets.variants.default") },
                "circle":  { file: "faces/usage/RamFaceCircle.qml", icon: "2", label: "Circle" }
            },
            additionalSettings: registry.usageCircleSettings
        },
        "temp": {
            name: I18n.t("quickactions.systemusage.temp"),
            icon: String.fromCodePoint(0xF050F),
            iconOffsetX: 0,
            defaultWidth: 180,
            defaultHeight: 130,
            defaultVariant: "default",
            variants: {
                "default": { file: "faces/usage/TempFace.qml", icon: "1", label: I18n.t("widgets.variants.default") },
                "circle":  { file: "faces/usage/TempFaceCircle.qml", icon: "2", label: "Circle" }
            },
            additionalSettings: registry.usageCircleSettings
        },
        "disk": {
            name: I18n.t("quickactions.systemusage.disk"),
            icon: String.fromCodePoint(0xF02CA),
            iconOffsetX: 0,
            defaultWidth: 180,
            defaultHeight: 130,
            defaultVariant: "default",
            variants: {
                "default": { file: "faces/usage/DiskFace.qml", icon: "1", label: I18n.t("widgets.variants.default") },
                "circle":  { file: "faces/usage/DiskFaceCircle.qml", icon: "2", label: "Circle" }
            },
            additionalSettings: registry.usageCircleSettings
        },
        "telemetry": {
            name: "CPU & RAM",
            icon: String.fromCodePoint(0xF035B),
            iconOffsetX: 0,
            defaultWidth: 260,
            defaultHeight: 118,
            defaultVariant: "default",
            variants: {
                "default": { file: "faces/usage/SystemTelemetryFace.qml", icon: "1", label: "Expressive" }
            }
        },
        "battery": {
            name: I18n.t("widgets.types.battery"),
            icon: String.fromCodePoint(0xF0079),
            iconOffsetX: 1,
            defaultWidth: 260,
            defaultHeight: 90,
            defaultVariant: "default",
            variants: {
                "default": { file: "faces/battery/BatteryFace.qml", icon: "1", label: I18n.t("widgets.variants.default") },
                "circle":  { file: "faces/battery/BatteryFaceCircle.qml", icon: "2", label: "Circle" }
            },
            additionalSettings: registry.usageCircleSettings
        },
        "github": {
            name: typeof I18n !== "undefined" ? I18n.t("widgets.types.github", "GitHub") : "GitHub",
            icon: String.fromCodePoint(0xF02A4),
            iconOffsetX: -1,
            defaultWidth: 540,
            defaultHeight: 180,
            defaultVariant: "default",
            variants: {
                "default": { file: "faces/github/GithubFace.qml", icon: "1", label: typeof I18n !== "undefined" ? I18n.t("widgets.variants.default", "Default") : "Default" }
            }
        },
        "timer": {
            name: "Timer",
            icon: String.fromCodePoint(0xF051B),
            defaultWidth: 360,
            defaultHeight: 310,
            defaultVariant: "default",
            variants: {
                "default": { file: "faces/timer/TimerFace.qml", icon: "1", label: "Timer, Stopwatch, Pomodoro" }
            }
        },
        "text": {
            name: "Text",
            icon: String.fromCodePoint(0xF0284),
            defaultWidth: 320,
            defaultHeight: 90,
            defaultVariant: "default",
            variants: {
                "default": { file: "faces/text/TextFace.qml", icon: "1", label: "Default" }
            },
            additionalSettings: [
                {
                    id: "textContent",
                    name: "Text",
                    icon: String.fromCodePoint(0xF0284),
                    iconFontSize: 16,
                    action: "textContent",
                    type: "custom",
                    row: "bottom",
                    property: "textContent",
                    accentColor: "surface0",
                    textColor: "mauve",
                    component: registry.textContentInputComponent
                },
                {
                    id: "fontFamily",
                    name: I18n.t("guide.theme.font.title"),
                    icon: String.fromCodePoint(0xF0284),
                    iconFontSize: 16,
                    action: "fontFamily",
                    type: "custom",
                    row: "top",
                    property: "fontFamily",
                    accentColor: "surface0",
                    textColor: "mauve",
                    component: registry.textFontComponent
                }
            ]
        },
        "youtube": {
            name: "YouTube",
            icon: String.fromCodePoint(0xF05C3),
            defaultWidth: 320,
            defaultHeight: 180,
            defaultVariant: "default",
            variants: {
                "default": { file: "faces/youtube/YoutubeFace.qml", icon: "1", label: I18n.t("widgets.variants.default") }
            }
        },
        "eyes": {
            name: "Eyes",
            icon: String.fromCodePoint(0xF0208),
            defaultWidth: 260,
            defaultHeight: 160,
            defaultVariant: "default",
            variants: {
                "default": { file: "faces/toy/EyesFace.qml", icon: "1", label: "Classic" }
            }
        }
    })

    function parseAnchors(item) {
        return LayoutMath.parseAnchors(item);
    }

    function getBarOffsets() {
        let pos = "top";
        let autohide = false;
        let isFill = false;

        if (typeof Config !== "undefined" && Config.rawSettings && Config.rawSettings.bar) {
            let b = Config.rawSettings.bar;
            if (b.position !== undefined) pos = String(b.position).toLowerCase().trim();
            if (b.autohide !== undefined) autohide = !!b.autohide;
            let s = b.style;
            if (typeof s === "string" && (s === "fill" || s === "edge")) isFill = true;
            else if (s && typeof s === "object" && (s.fill || s.mode === "fill")) isFill = true;
        }

        if (autohide) {
            return { top: 0, bottom: 0, left: 0, right: 0 };
        }

        let margin = isFill ? 0 : Scaler.s(4);
        let barSize = Scaler.s(40) + margin;

        let offsets = { top: 0, bottom: 0, left: 0, right: 0 };
        if (pos === "top") offsets.top = barSize;
        else if (pos === "bottom") offsets.bottom = barSize;
        else if (pos === "left") offsets.left = barSize;
        else if (pos === "right") offsets.right = barSize;

        return offsets;
    }

    function resolveDimension(val, maxVal, defaultVal) {
        return LayoutMath.resolveDimension(val, maxVal, defaultVal);
    }

    function resolvePosition(item, screenWidth, screenHeight, widgetWidth, widgetHeight) {
        return LayoutMath.resolvePosition(item, screenWidth, screenHeight, widgetWidth, widgetHeight, getBarOffsets());
    }

    function registerType(typeId, def) {
        if (!typeId || !def) return;
        let updated = Object.assign({}, types);
        updated[typeId] = def;
        types = updated;
    }

    function unregisterType(typeId) {
        if (!types[typeId]) return;
        let updated = Object.assign({}, types);
        delete updated[typeId];
        types = updated;
    }

    function toolbarComponent(type) {
        let t = types[type];
        if (t && t.toolbarComponent) {
            return t.toolbarComponent;
        }
        return defaultToolbarButtonComponent;
    }

    // a saved Music widget in the old "simpleLyrics" style is now the Lyrics widget (same style id)
    function migratedType(type, variant) {
        return (type === "music" && variant === "simpleLyrics") ? "lyrics" : type;
    }

    function faceFile(type, variant) {
        type = migratedType(type, variant);
        let t = types[type];
        if (!t) return "";
        let v = t.variants[variant] || t.variants[t.defaultVariant];
        return v ? Qt.resolvedUrl(v.file) : "";
    }

    function faceComponent(type, variant) {
        type = migratedType(type, variant);
        let t = types[type];
        if (!t) return null;
        let vKey = (variant && t.variants && t.variants[variant]) ? variant : t.defaultVariant;
        let cacheKey = type + "_" + vKey;
        if (componentCache[cacheKey]) {
            return componentCache[cacheKey];
        }
        let fileUrl = faceFile(type, vKey);
        if (!fileUrl) return null;
        let comp = Qt.createComponent(fileUrl);
        if (comp) {
            componentCache[cacheKey] = comp;
        }
        return comp;
    }

    function variantList(type) {
        let t = types[type];
        if (!t || !t.variants) return [];
        return Object.keys(t.variants).map(k => Object.assign({ id: k }, t.variants[k]));
    }

    function defaultVariant(type) {
        return types[type] ? types[type].defaultVariant : "";
    }

    function defaultSize(type) {
        let t = types[type];
        if (!t) return { w: 250, h: 120 };
        return {
            w: t.defaultWidth || 250,
            h: t.defaultHeight || 120
        };
    }

    function typeList() {
        return Object.keys(types).map(k => Object.assign({ id: k }, types[k]));
    }

    function additionalSettings(type, row, variant) {
        let t = types[type];
        if (!t || !t.additionalSettings) return [];
        let list = t.additionalSettings;
        if (variant !== undefined && variant !== null && variant !== "") {
            list = list.filter(s => {
                if (Array.isArray(s.variants)) return s.variants.includes(variant);
                if (s.variant) return s.variant === variant;
                return true;
            });
        }
        if (!row) return list;
        return list.filter(s => (s.row || "top") === row);
    }
}
