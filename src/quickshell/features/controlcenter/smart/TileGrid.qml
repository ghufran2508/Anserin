import QtQuick
import QtQuick.Layouts
import "../../../"

GridLayout {
    width: parent ? parent.width : 0
    columns: Night.control !== "default" ? 1 : 2
    columnSpacing: 8
    rowSpacing: Night.control !== "default" ? 0 : 8
}
