import QtQuick
import QtQuick.Layouts
import "../../"
import "../../ui"

Rectangle {
    id: micDropdown
    property var hostWin: null
    property var toolbarItem: null
    property var toolbarRowItem: null
    property var anchorWrapItem: null

    property bool showMenu: false
    property real itemHeight: s(40)
    property real toggleHeight: s(36)
    property real requiredHeight: toggleHeight + s(6) + (Audio.inputs.length === 0 ? s(44) : Math.min(s(220), Audio.inputs.length * itemHeight + s(12)))

    function s(v) { return hostWin ? hostWin.s(v) : Scaler.s(v); }

    width: s(280)
    height: showMenu ? requiredHeight : 0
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

    Behavior on height { NumberAnimation { duration: 350; easing.type: Easing.OutQuint } }
    Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

    visible: opacity > 0

    Toggle {
        id: noiseToggle
        anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
        anchors.margins: micDropdown.s(6)
        height: micDropdown.toggleHeight
        buttonText: I18n.t("screenshot.noise_suppression", "Noise suppression")
        buttonIcon: "󰟎"
        textFontSize: micDropdown.s(12)
        cornerRadius: ThemeBackend.borderRadius
        checked: micDropdown.hostWin ? micDropdown.hostWin.micNoiseSuppression : true
        accentColor: ThemeBackend.mauve
        baseColor: ThemeBackend.surface0
        textColor: ThemeBackend.text
        onToggled: checked => Config.setSetting("screenshot.micNoiseSuppression", checked)
    }

    Item {
        id: micListArea
        anchors.top: noiseToggle.bottom; anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom

        Text {
            visible: Audio.inputs.length === 0
            anchors.centerIn: parent
            text: I18n.t("screenshot.no_microphones")
            color: ThemeBackend.subtext0
            font.family: ThemeBackend.fontFamily
            font.pixelSize: micDropdown.s(12)
        }

        ListView {
            visible: Audio.inputs.length > 0
            anchors.fill: parent; anchors.margins: micDropdown.s(6)
            model: Audio.inputs
            clip: true
            spacing: micDropdown.s(2)
            delegate: Rectangle {
                width: ListView.view.width
                height: micDropdown.itemHeight
                radius: ThemeBackend.borderRadius
                color: maList.containsMouse ? ThemeBackend.surface0 : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: micDropdown.s(10)
                    anchors.rightMargin: micDropdown.s(10)
                    spacing: micDropdown.s(8)

                    Text {
                        text: "󰍬"
                        font.family: "Iosevka Nerd Font"
                        font.pixelSize: micDropdown.s(15)
                        color: (micDropdown.hostWin && micDropdown.hostWin.micDevice === modelData.name) ? ThemeBackend.mauve : ThemeBackend.subtext0
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            text: (typeof Audio !== "undefined" && Audio.getNodeName) ? Audio.getNodeName(modelData) : (modelData.description || modelData.name)
                            color: (micDropdown.hostWin && micDropdown.hostWin.micDevice === modelData.name) ? ThemeBackend.mauve : ThemeBackend.text
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: micDropdown.s(12)
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            visible: text !== ""
                            text: (typeof Audio !== "undefined" && Audio.getNodeSubDesc) ? Audio.getNodeSubDesc(modelData) : ""
                            color: ThemeBackend.subtext0
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: micDropdown.s(10)
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }
                }

                MouseArea {
                    id: maList
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Audio.setDefaultInput(modelData);
                        micDropdown.showMenu = false;
                    }
                }
            }
        }
    }
}
