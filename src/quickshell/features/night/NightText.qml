import QtQuick
import "../../"
import "."

Text {
    property int weight: Font.Normal
    font.family: Night.font
    font.pixelSize: 15
    font.weight: weight
    color: Night.text
    elide: Text.ElideRight
    textFormat: Text.PlainText
}
