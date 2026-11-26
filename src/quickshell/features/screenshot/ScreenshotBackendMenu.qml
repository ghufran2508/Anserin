import QtQuick
import QtQuick.Layouts
import "../../"
import "../../ui"

Rectangle {
    id: backendDropdown
    property var hostWin: null
    property var toolbarItem: null
    property var toolbarRowItem: null
    property var anchorWrapItem: null

    property bool showMenu: false
    property var backends: [
        { id: "gpu-screen-recorder", name: "GPU Recorder", desc: "gpu-screen-recorder", icon: "󰢮" },
        { id: "wf-recorder", name: "WF-Recorder", desc: "wf-recorder (region)", icon: "󰕧" }
    ]

    function s(v) { return hostWin ? hostWin.s(v) : Scaler.s(v); }

    width: s(190)
    height: showMenu ? (backends.length * s(42) + s(12)) : 0
    x: {
        let tw = toolbarItem ? toolbarItem.width : 0;
        let rx = toolbarRowItem ? toolbarRowItem.x : 0;
        let ax = anchorWrapItem ? anchorWrapItem.x : 0;
        let aw = anchorWrapItem ? anchorWrapItem.width : 0;
        return Math.max(s(8), Math.min(tw - width - s(8), rx + ax + (aw / 2) - (width / 2)));
    }

    anchors.bottom: (toolbarItem && toolbarItem.fitsOutsideBottom) ? undefined : parent.top
    anchors.bottomMargin: (toolbarItem && toolbarItem.fitsOutsideBottom) ? 0 : s(4)
    anchors.top: (toolbarItem && toolbarItem.fitsOutsideBottom) ? parent.bottom : undefined
    anchors.topMargin: (toolbarItem && toolbarItem.fitsOutsideBottom) ? s(4) : 0

    color: ThemeBackend.liquidGlass ? "transparent" : ThemeBackend.base
    WallpaperBlur { anchors.fill: parent; radius: parent.radius; z: -1 }
    border.color: Qt.rgba(ThemeBackend.text.r, ThemeBackend.text.g, ThemeBackend.text.b, 0.08)
    border.width: s(1)
    radius: ThemeBackend.borderRadius
    z: 50
    opacity: showMenu ? 1.0 : 0.0
    clip: true

    Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    visible: opacity > 0

    ListView {
        anchors.fill: parent
        anchors.margins: backendDropdown.s(6)
        model: backendDropdown.backends
        clip: true
        spacing: backendDropdown.s(2)
        delegate: Rectangle {
            width: ListView.view.width
            height: backendDropdown.s(40)
            radius: ThemeBackend.borderRadius
            color: maBackendItem.containsMouse ? ThemeBackend.surface0 : "transparent"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: backendDropdown.s(10)
                anchors.rightMargin: backendDropdown.s(10)
                spacing: backendDropdown.s(8)

                Text {
                    text: modelData.icon
                    font.family: "Iosevka Nerd Font"
                    font.pixelSize: backendDropdown.s(15)
                    color: (backendDropdown.hostWin && backendDropdown.hostWin.videoBackend === modelData.id) ? ThemeBackend.mauve : ThemeBackend.subtext0
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        text: modelData.name
                        color: (backendDropdown.hostWin && backendDropdown.hostWin.videoBackend === modelData.id) ? ThemeBackend.mauve : ThemeBackend.text
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: backendDropdown.s(12)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: modelData.desc
                        color: ThemeBackend.subtext0
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: backendDropdown.s(10)
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
            }

            MouseArea {
                id: maBackendItem
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (backendDropdown.hostWin) backendDropdown.hostWin.videoBackend = modelData.id;
                    backendDropdown.showMenu = false;
                }
            }
        }
    }
}
