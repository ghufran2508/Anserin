import QtQuick
import "../../"
import "."

// The plain calculator in the night looks. `host` is Calculator, which takes the keys and works it out.
Item {
    id: root
    property var host
    NightText {
        anchors.right: parent.right; width: parent.width; height: 24
        horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft
        text: root.host.copiedFlash ? I18n.t("quickactions.calculator.copied") : root.host.evaluated ? root.host.lastExpr : root.host.subText
        color: root.host.errorCode !== "" || root.host.copiedFlash ? Night.accent : Night.sub
    }
    NightNum {
        id: shown
        y: 24; width: parent.width; height: 120
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideLeft
        size: text.length > 14 ? 40 : text.length > 9 ? 56 : text.length > 6 ? 84 : 116
        text: root.host.expr === "" ? "0" : root.host.expr
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.host.handle("copy") }
    }
    Grid {
        id: keys
        y: 158; width: parent.width
        columns: 4; spacing: 2
        Repeater {
            model: root.host.mainKeys
            Item {
                id: key
                required property var modelData
                readonly property bool op: modelData.kind === "operator" || modelData.kind === "primary"
                width: (keys.width - 6) / 4; height: 66
                Rectangle { anchors.fill: parent; radius: 20; color: keyArea.containsMouse ? Qt.rgba(1, 1, 1, 0.07) : "transparent"; Behavior on color { ColorAnimation { duration: 150 } } }
                NightText { visible: !key.modelData.icon; anchors.centerIn: parent; text: key.modelData.label || ""; font.pixelSize: 25; color: key.op ? Night.accent : Night.text; scale: keyArea.pressed ? 0.88 : 1; Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } } }
                NightIcon { visible: Boolean(key.modelData.icon); anchors.centerIn: parent; text: key.modelData.icon || ""; font.pixelSize: 24; color: Night.text; scale: keyArea.pressed ? 0.88 : 1 }
                MouseArea { id: keyArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.host.handle(key.modelData.id) }
            }
        }
    }
    Row {
        y: keys.y + keys.height + 14; x: -13; spacing: 4
        NightButton { text: I18n.t("quickactions.calculator.mode.advanced"); onClicked: root.host.advanced = true }
        NightButton { text: I18n.t("quickactions.calculator.mode.converter"); onClicked: root.host.converter = true }
    }
}
