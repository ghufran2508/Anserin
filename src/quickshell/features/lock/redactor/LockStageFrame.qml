import QtQuick
import Quickshell.Widgets
import "../../../"
import "../"
import "../../../ui"

Item {
    id: frame

    property real screenW: 1920
    property real screenH: 1080
    property real k: 0.5
    property bool current: false
    property bool contentActive: true
    property string wallpaper: ""
    property string videoPath: ""
    property bool cleanPreview: false
    default property alias content: contentItem.data
    signal activated()

    width: frame.screenW * frame.k
    height: frame.screenH * frame.k

    // Soft studio accent halo behind active Lock Screen canvas (hidden in Clean Preview)
    Rectangle {
        anchors.fill: parent
        anchors.margins: -Scaler.s(6)
        radius: frame.cleanPreview ? 0 : Scaler.s(22)
        color: Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.12)
        visible: frame.current && !frame.cleanPreview
        z: -1
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: frame.cleanPreview ? 0 : Scaler.s(16)
        color: ThemeBackend.crust

        Image {
            anchors.fill: parent
            source: frame.wallpaper
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(frame.width, frame.height)
        }

        Loader {
            anchors.fill: parent
            active: frame.current && frame.videoPath !== ""
            sourceComponent: WallpaperMedia {
                path: frame.videoPath
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(ThemeBackend.scrimColor.r, ThemeBackend.scrimColor.g, ThemeBackend.scrimColor.b, 0.35)
        }

        Item {
            id: contentItem
            visible: frame.contentActive
            width: frame.screenW
            height: frame.screenH
            scale: frame.k
            transformOrigin: Item.TopLeft
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        radius: frame.cleanPreview ? 0 : Scaler.s(16)
        border.width: frame.cleanPreview ? 0 : Scaler.s(1.8)
        border.color: frame.current ? Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.72) : Qt.alpha(ThemeBackend.text, 0.18)
        z: 10
        Behavior on border.color { ColorAnimation { duration: 180 } }
    }

    MouseArea {
        anchors.fill: parent
        z: 20
        visible: !frame.current
        cursorShape: Qt.PointingHandCursor
        onClicked: frame.activated()
    }
}
