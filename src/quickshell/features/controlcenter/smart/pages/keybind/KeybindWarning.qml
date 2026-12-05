import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../../../../"
import "../../../../../ui/warning"

// The Warning shown when new keys are refused in Control -> Keybind (Mo: a Warning that names what already uses
// them). Its own overlay window, made only while it shows; the page holds Control open meanwhile.
PanelWindow {
    id: warnWin
    property string title: "Warning!"
    property string text: ""
    signal dialogClosed()

    WlrLayershell.namespace: "anserin-keybind-warning"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }

    WarningDialog {
        anchors.fill: parent
        onClosed: warnWin.dialogClosed()
        Component.onCompleted: show({ title: warnWin.title, text: warnWin.text })
    }
}
