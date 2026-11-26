import QtQuick
import QtQuick.Layouts
import "../../"
import "../../ui"

ColumnLayout {
    id: itemCol
    property var typeData: null
    property var redactor: null

    spacing: Scaler.s(6)
    Layout.alignment: Qt.AlignVCenter
    Layout.preferredWidth: Scaler.s(52)

    IconButton {
        size: Scaler.s(48)
        iconOffsetX: (itemCol.typeData && itemCol.typeData.iconOffsetX !== undefined) ? Scaler.s(itemCol.typeData.iconOffsetX) : 0
        cornerRadius: ThemeBackend.borderRadius
        buttonIcon: (itemCol.typeData && itemCol.typeData.icon) ? itemCol.typeData.icon : ""
        iconFontSize: Scaler.s(22)
        accentColor: ThemeBackend.surface0
        textColor: ThemeBackend.text
        Layout.alignment: Qt.AlignHCenter
        scale: isHoveredOrHighlighted ? 1.10 : 1.0
        Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutQuint } }

        onClicked: {
            if (itemCol.redactor && itemCol.typeData) {
                itemCol.redactor.addWidget(itemCol.typeData.id);
            }
        }
    }

    Text {
        text: (itemCol.typeData && itemCol.typeData.name) ? itemCol.typeData.name : (itemCol.typeData ? itemCol.typeData.id : "")
        font.family: ThemeBackend.fontFamily
        font.pixelSize: Scaler.s(11)
        font.bold: true
        color: ThemeBackend.subtext0
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: Scaler.s(52)
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        maximumLineCount: 1
        Layout.bottomMargin: Scaler.s(2)
    }
}
