import QtQuick
import "../../../"

Item {
    id: beamRoot
    property real coreThickness: 2.2
    property bool isError: false
    visible: false
    height: coreThickness * 3.8
    transformOrigin: Item.Left

    // Wide soft outer bloom
    Rectangle {
        anchors.fill: parent
        radius: height * 0.5
        color: beamRoot.isError
            ? Qt.alpha(ThemeBackend.red, 0.28)
            : Qt.rgba(0.96, 0.79, 0.49, 0.24)
    }
    // Crisp incandescent inner laser core
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: beamRoot.coreThickness
        radius: height * 0.5
        color: beamRoot.isError ? ThemeBackend.red : Qt.rgba(1.0, 0.96, 0.88, 0.94)
    }
}
