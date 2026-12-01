import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../"
import "../../ui/warning"

// On-demand Anserin WarningDialog shown ONLY when enabling Live previews in StageDock.
PanelWindow {
    id: warnWin
    signal dialogClosed()

    WlrLayershell.namespace: "anserin-stage-warning"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }

    WarningDialog {
        id: liveWarnDlg
        anchors.fill: parent
        cancellable: true
        onAccepted: StageDockManager.confirmLiveMode()
        onCancelled: StageDockManager.cancelLiveMode()
        onClosed: warnWin.dialogClosed()
        Component.onCompleted: {
            show({
                title: "Live previews",
                text: "Live mode streams up to 4 parked windows in real time while Stage Dock is open, which increases CPU and GPU usage (especially if Pinned is also enabled).\n\nStreaming pauses automatically (0% overhead) whenever the strip is folded."
            });
        }
    }
}
