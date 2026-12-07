import QtQuick
import "../../"
import "."

Text {
    font.family: ThemeBackend.iconFont
    font.pixelSize: 22
    color: Night.sub
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    Behavior on color { ColorAnimation { duration: 250 } }
}
