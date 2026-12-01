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
        return !v || v === "simpleLyrics";
    }

    visible: isApplicable
    implicitWidth: selector.implicitWidth
    implicitHeight: selector.implicitHeight

    function syncValue() {
        let w = settingRoot.targetWidget;
        if (!w) return;
        let cur = (w.lyricsLines !== undefined) ? w.lyricsLines : 1;
        if (selector.value !== cur) {
            selector.setValue(cur);
        }
    }

    Component.onCompleted: syncValue()
    onTargetWidgetChanged: syncValue()

    Connections {
        target: settingRoot.targetWidget
        ignoreUnknownSignals: true
        function onLyricsLinesChanged() {
            settingRoot.syncValue();
        }
    }

    NumberSelector {
        id: selector
        anchors.centerIn: parent
        implicitWidth: Scaler.s(120)
        implicitHeight: Scaler.s(32)
        from: 0
        to: 4
        stepSize: 1
        decimals: 0
        value: {
            let w = settingRoot.targetWidget;
            return (w && w.lyricsLines !== undefined) ? w.lyricsLines : 1;
        }
        specialZeroText: "0"
        fontFamily: (typeof ThemeBackend !== "undefined" && ThemeBackend.fontFamily) ? ThemeBackend.fontFamily : "JetBrains Mono"
        accentColor: (typeof ThemeBackend !== "undefined" && ThemeBackend.mauve) ? ThemeBackend.mauve : "#cba6f7"
        baseColor: (typeof ThemeBackend !== "undefined" && ThemeBackend.surface0) ? ThemeBackend.surface0 : "#313244"
        buttonColor: (typeof ThemeBackend !== "undefined" && ThemeBackend.surface1) ? ThemeBackend.surface1 : "#45475a"
        textColor: (typeof ThemeBackend !== "undefined" && ThemeBackend.text) ? ThemeBackend.text : "#cdd6f4"
        buttonTextColor: (typeof ThemeBackend !== "undefined" && ThemeBackend.subtext1) ? ThemeBackend.subtext1 : "#bac2de"
        cornerRadius: (typeof ThemeBackend !== "undefined" && ThemeBackend.borderRadius !== undefined) ? ThemeBackend.borderRadius : 10

        onTriggered: {
            let w = settingRoot.targetWidget;
            let val = Math.round(selector.value);
            if (w) {
                w.lyricsLines = val;
                if (typeof w.linesBehind !== "undefined") w.linesBehind = val;
                if (typeof w.linesAfter !== "undefined") w.linesAfter = val;
            }
            if (settingRoot.redactor) {
                if (typeof settingRoot.redactor.setWidgetProperty === "function") {
                    settingRoot.redactor.setWidgetProperty("lyricsLines", val);
                } else if (typeof settingRoot.redactor.updateWidgetProperty === "function") {
                    settingRoot.redactor.updateWidgetProperty(w, "lyricsLines", val);
                } else if (typeof settingRoot.redactor.saveConfig === "function") {
                    settingRoot.redactor.saveConfig();
                } else if (typeof settingRoot.redactor.save === "function") {
                    settingRoot.redactor.save();
                }
            }
        }
    }
}
