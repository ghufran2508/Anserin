import QtQuick
import "../../"
import "."

NightRow {
    id: root
    used: 196 + (go.visible ? go.width + 10 : 0)
    Item {
        anchors.right: go.visible ? go.left : parent.right; anchors.rightMargin: go.visible ? 10 : 0
        y: 6; width: 196; height: 38
        clip: true
        TextInput {
            id: input
            anchors.fill: parent
            horizontalAlignment: TextInput.AlignRight; verticalAlignment: TextInput.AlignVCenter
            text: root.src.text
            font.family: Night.font; font.pixelSize: 15
            color: Night.text
            selectByMouse: true
            selectionColor: Qt.alpha(Night.accent, 0.35)
            onTextEdited: root.src.edited(text)
            onAccepted: { root.src.submitted(text); focus = false; }
            Keys.onEscapePressed: focus = false
        }
        NightText { anchors.fill: parent; visible: input.text === "" && !input.activeFocus; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: root.src.placeholder; color: Night.dim }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: input.activeFocus ? Night.accent : Night.hair; Behavior on color { ColorAnimation { duration: 200 } } }
    }
    NightButton { id: go; visible: root.src.actionText !== ""; anchors.right: parent.right; y: 6; solid: true; hug: 16; text: root.src.actionText; onClicked: { input.focus = false; root.src.submitted(input.text); } }
}
