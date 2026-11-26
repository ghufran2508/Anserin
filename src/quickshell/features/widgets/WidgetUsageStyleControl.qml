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

    implicitWidth: styleSwitch.implicitWidth
    implicitHeight: styleSwitch.implicitHeight

    readonly property var styleOptions: [
        { id: "wave", label: I18n.t("widgets.style.wave", "Wave") },
        { id: "circle", label: I18n.t("widgets.style.circle", "Circle") }
    ]

    function syncValue() {
        let w = settingRoot.targetWidget;
        if (!w) return;
        let idx = (w.sineWave === false) ? 1 : 0;
        if (styleSwitch.currentIndex !== idx) styleSwitch.currentIndex = idx;
    }

    Component.onCompleted: syncValue()
    onTargetWidgetChanged: syncValue()

    Connections {
        target: settingRoot.targetWidget
        ignoreUnknownSignals: true
        function onSineWaveChanged() {
            settingRoot.syncValue();
        }
    }

    Switch {
        id: styleSwitch
        anchors.centerIn: parent
        implicitHeight: Scaler.s(34)
        implicitWidth: Scaler.s(140)
        accentColor: ThemeBackend.mauve
        baseColor: ThemeBackend.surface0
        textColor: ThemeBackend.text
        activeTextColor: ThemeBackend.crust
        cornerRadius: ThemeBackend.borderRadius
        fontPixelSize: Scaler.s(11)
        options: settingRoot.styleOptions.map(o => o.label)

        onToggled: (idx) => {
            if (idx < 0 || idx >= settingRoot.styleOptions.length) return;
            let val = settingRoot.styleOptions[idx].id === "wave";
            let w = settingRoot.targetWidget;
            if (w && w.sineWave !== undefined) w.sineWave = val;
            if (settingRoot.redactor) settingRoot.redactor.setWidgetProperty("sineWave", val);
        }
    }
}
