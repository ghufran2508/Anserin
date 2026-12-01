import QtQuick
import QtQuick.Layouts
import "../../../"
import "." as Local

Row {
    id: keypad
    property var hostRoot: null

    function s(v) { return hostRoot ? hostRoot.s(v) : Scaler.s(v); }

    spacing: keypad.blockGap

    readonly property real blockGap: Math.round(s(14))
    readonly property real unitW: (hostRoot && hostRoot.advanced) ? (width - blockGap) / 8 : width / 4
    readonly property real unitH: height / 5

    Row {
        id: sciBlock
        visible: keypad.hostRoot ? keypad.hostRoot.advanced : false
        height: parent.height

        Repeater {
            model: keypad.hostRoot ? keypad.hostRoot.sciGroups : []

            delegate: ColumnLayout {
                id: sciGroup
                spacing: 0
                property var groupKeys: modelData

                Repeater {
                    model: sciGroup.groupKeys

                    delegate: Local.CalculatorKey {
                        cellWidth: keypad.unitW
                        cellHeight: keypad.unitH
                        keyMargin: Math.round(keypad.s(2))
                        cornerRadius: Math.round(keypad.s(10))
                        textFontSize: Math.round(keypad.s(13))
                        buttonText: keypad.hostRoot ? keypad.hostRoot.sciLabel(modelData) : ""
                        kind: modelData === "angle" ? "operator" : "normal"
                        active: modelData === "inv" && keypad.hostRoot && keypad.hostRoot.inverse
                        alt: keypad.hostRoot && keypad.hostRoot.inverse && keypad.hostRoot.shiftable.indexOf(modelData) !== -1
                        onClicked: { if (keypad.hostRoot) keypad.hostRoot.handle(modelData); }
                    }
                }
            }
        }
    }

    GridLayout {
        id: mainGrid
        width: keypad.unitW * 4
        height: parent.height
        columns: 4
        rowSpacing: 0
        columnSpacing: 0

        Repeater {
            model: keypad.hostRoot ? keypad.hostRoot.mainKeys : []

            delegate: Local.CalculatorKey {
                columnSpan: modelData.span !== undefined ? modelData.span : 1
                cellWidth: keypad.unitW
                cellHeight: keypad.unitH
                keyMargin: Math.round(keypad.s(2))
                cornerRadius: Math.round(keypad.s(10))
                textFontSize: Math.round(keypad.s(17))
                iconFontSize: Math.round(keypad.s(16))
                buttonText: modelData.label !== undefined ? modelData.label : ""
                buttonIcon: modelData.icon !== undefined ? modelData.icon : ""
                kind: modelData.kind !== undefined ? modelData.kind : "normal"
                onClicked: { if (keypad.hostRoot) keypad.hostRoot.handle(modelData.id); }
            }
        }
    }
}
