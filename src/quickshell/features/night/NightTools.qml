import QtQuick
import "../../"
import "."

// The Hub's two buttons: Edit module and the File page.
Row {
    id: root
    property var hub
    spacing: 2
    NightButton { width: 38; icon: "\u{F03EB}"; onClicked: { Sounds.playSfx("reusables/clickbutton/click.wav"); root.hub.editModules(); } }
    NightButton { width: 38; icon: root.hub.fileMode ? "\u{F0770}" : "\u{F024B}"; on: root.hub.fileMode; onClicked: { Sounds.playSfx(root.hub.fileMode ? "reusables/toggle/sfx.wav" : "reusables/switch/sfx.wav"); root.hub.toggleFile(); } }
}
