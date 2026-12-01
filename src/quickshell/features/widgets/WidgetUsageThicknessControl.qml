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

    implicitWidth: thicknessSelector.implicitWidth
    implicitHeight: thicknessSelector.implicitHeight

    function syncValue() {
        let w = settingRoot.targetWidget;
        if (!w) return;
        let cur = (w.lineThickness !== undefined) ? w.lineThickness : 8;
        if (thicknessSelector.value !== cur) thicknessSelector.setValue(cur);
    }

    Component.onCompleted: syncValue()
    onTargetWidgetChanged: syncValue()

    Connections {
        target: settingRoot.targetWidget
        ignoreUnknownSignals: true
        function onLineThicknessChanged() {
            settingRoot.syncValue();
        }
    }

    NumberSelector {
        id: thicknessSelector
        anchors.centerIn: parent
        implicitWidth: Scaler.s(120)
        implicitHeight: Scaler.s(32)
        from: 3
        to: 16
        stepSize: 0.5
        decimals: 1
        value: {
            let w = settingRoot.targetWidget;
            return (w && w.lineThickness !== undefined) ? w.lineThickness : 8;
        }
        fontFamily: ThemeBackend.fontFamily
        accentColor: ThemeBackend.mauve
        baseColor: ThemeBackend.surface0
        buttonColor: ThemeBackend.surface1
        textColor: ThemeBackend.text
        buttonTextColor: ThemeBackend.subtext1
        cornerRadius: ThemeBackend.borderRadius

        onTriggered: {
            let val = thicknessSelector.value;
            let w = settingRoot.targetWidget;
            if (w && w.lineThickness !== undefined) w.lineThickness = val;
            if (settingRoot.redactor) settingRoot.redactor.setWidgetProperty("lineThickness", val);
        }
    }
}
