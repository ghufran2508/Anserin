import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../../"
import "../../../ui/warning"

// Shown when Duck space is picked in Theme -> Lock screen (same full-screen WarningDialog as Live previews and the
// black hole styles). Explains the intro (click to skip), sound/power placement, and the one-time media pack download.
PanelWindow {
    id: warnWin
    property bool needsDownload: false
    property string packSizeLabel: "~16 MB"
    signal accepted()
    signal cancelled()
    signal dialogClosed()

    WlrLayershell.namespace: "anserin-duckspace-warning"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }

    WarningDialog {
        anchors.fill: parent
        cancellable: true
        onAccepted: warnWin.accepted()
        onCancelled: warnWin.cancelled()
        onClosed: warnWin.dialogClosed()
        Component.onCompleted: show({
            title: "Duck space",
            text: (warnWin.needsDownload
                ? ("Duck space uses a separate video & audio pack (" + warnWin.packSizeLabel + ") so Anserin updates stay small. Confirming will download it once to ~/.local/state/anserin/lock/duckspace/.\n\n")
                : "")
                + "Every time the screen locks, Duck space plays a ~24 second intro video before the password field appears (click anywhere to skip it). Sound and lofi music can be toggled below.\n\n"
                + "Suspend, Reboot and Power off are in the round button at the bottom right of the lock screen."
        })
    }
}
