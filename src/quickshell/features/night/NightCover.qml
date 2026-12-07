import QtQuick
import "../../"
import "."

// A song's cover as a square picture a shader can wear (`texture`); never seen itself.
Item {
    id: root
    property string art: ""
    readonly property bool ready: art === "" || img.status === Image.Ready || img.status === Image.Error
    readonly property alias texture: tex
    width: 192; height: 192
    Item {
        id: face
        anchors.fill: parent
        clip: true
        Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: Qt.darker(Night.accent, 1.3) } GradientStop { position: 1; color: Qt.darker(Night.accent, 5) } } }
        Image { id: img; anchors.fill: parent; source: root.art; fillMode: Image.PreserveAspectCrop; asynchronous: true; retainWhileLoading: true; sourceSize.height: 384 }
    }
    ShaderEffectSource { id: tex; anchors.fill: parent; sourceItem: face; hideSource: true; visible: false; smooth: true; mipmap: true; textureSize: Qt.size(384, 384) }
}
