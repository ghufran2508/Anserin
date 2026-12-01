import QtQuick
import Quickshell
import Quickshell.Wayland

// Duck space scene 9. The compositor draws nothing behind a session lock, so the slide happens after unlocking:
// a black cover on every screen is created (still hidden under the lock) when the dive starts; once `locked`
// turns false it slides up over the desktop and reports `finished`. It never takes keyboard or mouse input.
Variants {
    id: root
    property bool locked: true
    signal finished()

    model: Quickshell.screens

    PanelWindow {
        id: win
        required property var modelData
        screen: modelData
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "anserin-duckspace-reveal"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        color: "transparent"
        mask: Region {}

        property real slide: 0

        Rectangle {
            width: parent.width
            height: parent.height
            y: -parent.height * win.slide
            color: "black"
        }

        SequentialAnimation {
            running: !root.locked
            PauseAnimation { duration: 90 }
            NumberAnimation { target: win; property: "slide"; to: 1; duration: 650; easing.type: Easing.InOutCubic }
            ScriptAction { script: root.finished() }
        }

        // never leave a black screen behind if the unlock stalls
        Timer { interval: 4000; running: true; onTriggered: root.finished() }
    }
}
