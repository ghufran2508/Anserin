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

    implicitWidth: Scaler.s(240)
    implicitHeight: Scaler.s(34)

    function syncValue() {
        let w = settingRoot.targetWidget;
        if (!w || textInput.hasFocus) return;
        let cur = w.textContent !== undefined ? String(w.textContent) : "";
        if (textInput.text !== cur) textInput.text = cur;
    }

    Component.onCompleted: syncValue()
    onTargetWidgetChanged: syncValue()

    Connections {
        target: settingRoot.targetWidget
        ignoreUnknownSignals: true
        function onTextContentChanged() {
            settingRoot.syncValue();
        }
    }

    Input {
        id: textInput
        anchors.fill: parent
        placeholderText: "Enter text"
        fontPixelSize: Scaler.s(12)
        baseColor: ThemeBackend.surface0
        accentColor: ThemeBackend.mauve
        textColor: ThemeBackend.text
        subTextColor: ThemeBackend.subtext0
        borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
        cornerRadius: ThemeBackend.borderRadius
        horizontalPadding: Scaler.s(10)

        onTextEdited: function(newText) {
            let w = settingRoot.targetWidget;
            if (w && w.textContent !== undefined) w.textContent = newText;
            if (settingRoot.redactor) settingRoot.redactor.setWidgetProperty("textContent", newText);
        }
    }
}
