import QtQuick
import "../../"
import "../../ui"

Item {
    id: settingRoot
    property var typeData: null
    property var settingData: null
    property var redactor: null
    property var widget: null
    property var widgetData: null
    property var item: null

    readonly property var targetWidget: {
        if (settingRoot.widget) return settingRoot.widget;
        if (settingRoot.widgetData) return settingRoot.widgetData;
        if (settingRoot.item) return settingRoot.item;
        if (settingRoot.redactor) {
            if (settingRoot.redactor.selectedWidget) return settingRoot.redactor.selectedWidget;
            if (settingRoot.redactor.currentWidget) return settingRoot.redactor.currentWidget;
            if (settingRoot.redactor.activeWidget) return settingRoot.redactor.activeWidget;
            if (settingRoot.redactor.widget) return settingRoot.redactor.widget;
        }
        if (typeof Config !== "undefined" && Config.selectedWidget) return Config.selectedWidget;
        return null;
    }

    readonly property bool isApplicable: {
        let w = settingRoot.targetWidget;
        if (!w) return true;
        let v = w.variant || (settingRoot.typeData ? settingRoot.typeData.variant : "");
        return !v || v === "lyrics" || v === "simpleLyrics";
    }

    visible: isApplicable
    implicitWidth: alignSwitch.implicitWidth
    implicitHeight: alignSwitch.implicitHeight

    readonly property var alignOptions: [
        { id: "left", label: typeof I18n !== "undefined" ? I18n.t("widgets.align.left", "Left") : "Left" },
        { id: "center", label: typeof I18n !== "undefined" ? I18n.t("widgets.align.center", "Center") : "Center" },
        { id: "right", label: typeof I18n !== "undefined" ? I18n.t("widgets.align.right", "Right") : "Right" }
    ]

    function syncValue() {
        let w = settingRoot.targetWidget;
        if (!w) return;
        let cur = (w.lyricsAlignment !== undefined && w.lyricsAlignment !== "") ? w.lyricsAlignment : ((w.alignment !== undefined && w.alignment !== "") ? w.alignment : "left");
        for (let i = 0; i < alignOptions.length; i++) {
            if (alignOptions[i].id === cur) {
                if (alignSwitch.currentIndex !== i) {
                    alignSwitch.currentIndex = i;
                }
                break;
            }
        }
    }

    Component.onCompleted: syncValue()
    onTargetWidgetChanged: syncValue()

    Connections {
        target: settingRoot.targetWidget
        ignoreUnknownSignals: true
        function onLyricsAlignmentChanged() {
            settingRoot.syncValue();
        }
        function onAlignmentChanged() {
            settingRoot.syncValue();
        }
    }

    Switch {
        id: alignSwitch
        anchors.centerIn: parent
        implicitHeight: Scaler.s(32)
        implicitWidth: Scaler.s(160)
        accentColor: (typeof ThemeBackend !== "undefined" && ThemeBackend.mauve) ? ThemeBackend.mauve : "#cba6f7"
        baseColor: (typeof ThemeBackend !== "undefined" && ThemeBackend.surface0) ? ThemeBackend.surface0 : "#313244"
        textColor: (typeof ThemeBackend !== "undefined" && ThemeBackend.text) ? ThemeBackend.text : "#cdd6f4"
        activeTextColor: (typeof ThemeBackend !== "undefined" && ThemeBackend.crust) ? ThemeBackend.crust : "#11111b"
        cornerRadius: (typeof ThemeBackend !== "undefined" && ThemeBackend.borderRadius !== undefined) ? ThemeBackend.borderRadius : 10
        fontPixelSize: Scaler.s(11)
        options: alignOptions.map(o => o.label || o.id)

        onToggled: (idx) => {
            if (idx < 0 || idx >= alignOptions.length) return;
            let val = alignOptions[idx].id;
            let w = settingRoot.targetWidget;
            if (w) {
                w.lyricsAlignment = val;
                if (typeof w.alignment !== "undefined") w.alignment = val;
            }
            if (settingRoot.redactor) {
                if (typeof settingRoot.redactor.setWidgetProperty === "function") {
                    settingRoot.redactor.setWidgetProperty("lyricsAlignment", val);
                } else if (typeof settingRoot.redactor.updateWidgetProperty === "function") {
                    settingRoot.redactor.updateWidgetProperty(w, "lyricsAlignment", val);
                } else if (typeof settingRoot.redactor.saveConfig === "function") {
                    settingRoot.redactor.saveConfig();
                } else if (typeof settingRoot.redactor.save === "function") {
                    settingRoot.redactor.save();
                }
            }
        }
    }
}
