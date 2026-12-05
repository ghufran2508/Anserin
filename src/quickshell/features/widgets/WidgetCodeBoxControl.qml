import QtQuick
import "../../"
import "../../ui"

// Edit widget control for the Lyrics widget's Code style: the editor's box behind the code, off or on (codeBox).
// Same wiring as WidgetLyricsAlignControl.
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
        return null;
    }

    implicitWidth: boxSwitch.implicitWidth
    implicitHeight: boxSwitch.implicitHeight

    function syncValue() {
        const w = settingRoot.targetWidget;
        const on = Boolean(w && w.codeBox === true);
        if (boxSwitch.currentIndex !== (on ? 1 : 0)) boxSwitch.currentIndex = on ? 1 : 0;
    }
    Component.onCompleted: syncValue()
    onTargetWidgetChanged: syncValue()
    Connections {
        target: settingRoot.targetWidget
        ignoreUnknownSignals: true
        function onCodeBoxChanged() { settingRoot.syncValue(); }
    }

    Switch {
        id: boxSwitch
        anchors.centerIn: parent
        implicitHeight: Scaler.s(32)
        implicitWidth: Scaler.s(140)
        accentColor: ThemeBackend.mauve
        baseColor: ThemeBackend.surface0
        textColor: ThemeBackend.text
        activeTextColor: ThemeBackend.crust
        cornerRadius: ThemeBackend.borderRadius !== undefined ? ThemeBackend.borderRadius : 10
        fontPixelSize: Scaler.s(11)
        options: ["No box", "Box"]

        onToggled: (idx) => {
            const val = idx === 1;
            const w = settingRoot.targetWidget;
            if (w) w.codeBox = val;
            if (settingRoot.redactor && typeof settingRoot.redactor.setWidgetProperty === "function")
                settingRoot.redactor.setWidgetProperty("codeBox", val);
        }
    }
}
