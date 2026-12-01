import QtQuick
import QtQuick.Layouts
import "../../"
import "../../ui"

// Quick toggle button tile for SystemPanel.
Rectangle {
    id: qaBtn
    property var panel
    Layout.fillWidth: true
    Layout.fillHeight: true
    radius: panel.cardRadius

    property bool isActive: false
    property string iconText: ""
    property color activeColor: ThemeBackend.blue
    readonly property bool isHovered: qaMa.containsMouse
    property real customFontSize: 0
    property string customFontFamily: ""

    signal leftClicked()
    signal rightClicked()

    color: isActive ? activeColor : (qaMa.containsMouse ? (tileGlass1.active ? "transparent" : ThemeBackend.surface1) : (tileGlass1.active ? "transparent" : Qt.darker(ThemeBackend.surface0, 1.04)))
    GlassFill { id: tileGlass1; anchors.fill: parent; radius: parent.radius; tintColor: ThemeBackend.surface0; tintAmount: ThemeBackend.glassTint; sharp: true; frost: ThemeBackend.glassFrost; rim: 0.9; z: -1 }
    Behavior on color {
        enabled: qaBtn.panel.visible
        ColorAnimation { duration: 150 }
    }

    scale: qaMa.pressed ? 0.95 : (qaMa.containsMouse ? 1.01 : 1.0)
    Behavior on scale {
        enabled: qaBtn.panel.visible
        NumberAnimation { duration: 200; easing.type: Easing.OutQuart }
    }

    Text {
        anchors.centerIn: parent
        font.family: qaBtn.customFontFamily !== "" ? qaBtn.customFontFamily : ThemeBackend.iconFont
        font.pixelSize: qaBtn.customFontSize > 0 ? qaBtn.customFontSize : qaBtn.panel.s(18)
        font.weight: qaBtn.customFontSize > 0 ? Font.Bold : Font.Normal
        color: qaBtn.isActive ? ThemeBackend.crust : (qaMa.containsMouse ? ThemeBackend.text : ThemeBackend.subtext0)
        text: qaBtn.iconText
        Behavior on color {
            enabled: qaBtn.panel.visible
            ColorAnimation { duration: 150 }
        }
    }

    MouseArea {
        id: qaMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) qaBtn.rightClicked();
            else qaBtn.leftClicked();
        }
    }
}
