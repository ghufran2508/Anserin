import QtQuick
import "../../"
import "../controlcenter/smart" as Smart
import "."

// The Control tab in the night looks. The settings live only while it is open.
Loader {
    id: settings
    property var ctrl
    property var closeSeq
    property bool thread: true           // false: the look has the categories somewhere else
    readonly property bool on: ctrl.visible && ctrl.page === "control"
    readonly property bool listening: Boolean(item && item.shortcutListening)
    asynchronous: true
    active: on
    opacity: status === Loader.Ready ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 280 } }
    function showRequested() {
        if (!item || settings.ctrl.requestedSettings === "") return;
        item.gotoKey(settings.ctrl.requestedSettings);
        settings.ctrl.requestedSettings = "";
    }
    onLoaded: showRequested()
    Connections { target: settings.ctrl; function onRequestedSettingsChanged() { settings.showRequested(); } }
    sourceComponent: Smart.SmartControl {
        night: true
        thread: settings.thread
        active: settings.on
        onCloseRequested: settings.closeSeq.start()
    }
}
