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

    readonly property var targetWidget: settingRoot.widget || settingRoot.widgetData || settingRoot.item || null
    readonly property string defaultLabel: "Default"
    readonly property var blockedPatterns: [".notdef", "cursor", "emoji", "symbol", "pcf"]
    property var fontNames: []

    implicitWidth: Scaler.s(200)
    implicitHeight: Scaler.s(34)

    function loadFonts() {
        let seen = new Set();
        let names = [];
        let add = function(name) {
            let key = name.toLowerCase().trim();
            if (key === "" || seen.has(key)) return;
            for (let i = 0; i < settingRoot.blockedPatterns.length; i++) {
                if (key.indexOf(settingRoot.blockedPatterns[i]) !== -1) return;
            }
            seen.add(key);
            names.push(name);
        };
        let bundled = ThemeBackend.bundledNames;
        for (let i = 0; i < bundled.length; i++) add(bundled[i]);
        let rest = [];
        let raw = Qt.fontFamilies();
        for (let i = 0; i < raw.length; i++) {
            if (!seen.has(raw[i].toLowerCase().trim())) rest.push(raw[i]);
        }
        rest.sort(function(a, b) { return a.localeCompare(b); });
        for (let i = 0; i < rest.length; i++) add(rest[i]);
        let w = settingRoot.targetWidget;
        if (w && w.fontFamily) add(String(w.fontFamily));
        settingRoot.fontNames = names;
    }

    function syncValue() {
        let w = settingRoot.targetWidget;
        if (!w) return;
        let cur = w.fontFamily !== undefined ? String(w.fontFamily) : "";
        if (cur !== "" && settingRoot.fontNames.indexOf(cur) === -1) settingRoot.loadFonts();
        let idx = cur === "" ? 0 : settingRoot.fontNames.indexOf(cur) + 1;
        if (fontDropdown.currentIndex !== idx) fontDropdown.currentIndex = idx;
    }

    Component.onCompleted: {
        loadFonts();
        syncValue();
    }
    onTargetWidgetChanged: syncValue()

    Connections {
        target: settingRoot.targetWidget
        ignoreUnknownSignals: true
        function onFontFamilyChanged() {
            settingRoot.syncValue();
        }
    }

    Dropdown {
        id: fontDropdown
        anchors.fill: parent
        options: [settingRoot.defaultLabel].concat(settingRoot.fontNames)
        placeholderText: I18n.t("guide.theme.font.select")
        useOptionAsFontFamily: true
        accentColor: ThemeBackend.mauve
        baseColor: ThemeBackend.surface0
        dropdownColor: ThemeBackend.base
        borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
        textColor: ThemeBackend.text
        activeTextColor: ThemeBackend.crust
        cornerRadius: ThemeBackend.borderRadius
        fontPixelSize: Scaler.s(11)

        onValueChanged: function(index, value) {
            let val = index <= 0 ? "" : value;
            let w = settingRoot.targetWidget;
            if (w && w.fontFamily !== undefined && w.fontFamily === val) return;
            if (w && w.fontFamily !== undefined) w.fontFamily = val;
            if (settingRoot.redactor) settingRoot.redactor.setWidgetProperty("fontFamily", val);
        }
    }
}
