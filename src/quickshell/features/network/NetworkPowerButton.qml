import QtQuick
import "../../"

Item {
    id: powerToggleContainer
    property var hostWin: null
    z: 100

    function s(v) { return hostWin ? hostWin.s(v) : Scaler.s(v); }

    property real pwrIntroProg: hostWin ? hostWin.easeOut(hostWin.animWin(hostWin.introState, 0.10, 0.35)) : 1.0
    opacity: pwrIntroProg
    scale: hostWin ? hostWin.easeBack(hostWin.animWin(hostWin.introState, 0.10, 0.35)) : 1.0

    property real pwrMorph: (hostWin && hostWin.currentPower) ? 1.0 : 0.0
    Behavior on pwrMorph {
        enabled: powerToggleContainer.hostWin ? (powerToggleContainer.hostWin.powerAnimAllowed && powerToggleContainer.hostWin.visible) : false
        NumberAnimation { duration: 800; easing.type: Easing.InOutQuint }
    }

    width: s(140) + (s(42) - s(140)) * pwrMorph
    height: width

    x: parent ? (((parent.width / 2) - s(70)) + ((parent.width - s(24) - s(42)) - ((parent.width / 2) - s(70))) * pwrMorph) : 0
    y: parent ? ((((parent.height - s(65)) / 2) - s(70)) + ((parent.height - s(24) - s(42)) - (((parent.height - s(65)) / 2) - s(70))) * pwrMorph) : 0

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: powerToggleContainer.s(2)
        anchors.bottomMargin: -powerToggleContainer.s(2)
        radius: width / 2
        color: Qt.rgba(0, 0, 0, 0.16)
        z: -1
    }

    Rectangle {
        id: powerBtnRect
        anchors.fill: parent
        radius: width / 2

        scale: pwrMa.pressed ? 0.95 : (pwrMa.containsMouse ? 1.05 : 1.0)
        Behavior on scale { enabled: powerToggleContainer.hostWin ? powerToggleContainer.hostWin.visible : false; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

        color: (powerToggleContainer.hostWin && powerToggleContainer.hostWin.currentPower) ? "transparent" : (pwrMa.containsMouse ? Qt.lighter(ThemeBackend.base, 1.6) : Qt.lighter(ThemeBackend.base, 1.3))
        Behavior on color { enabled: powerToggleContainer.hostWin ? powerToggleContainer.hostWin.visible : false; ColorAnimation { duration: 200 } }

        border.color: (powerToggleContainer.hostWin && powerToggleContainer.hostWin.currentPowerPending) ? powerToggleContainer.hostWin.activeColor : ((powerToggleContainer.hostWin && powerToggleContainer.hostWin.currentPower) ? "transparent" : (pwrMa.containsMouse ? Qt.lighter(ThemeBackend.base, 1.45) : Qt.lighter(ThemeBackend.base, 1.25)))
        border.width: 1
        Behavior on border.color { enabled: powerToggleContainer.hostWin ? (powerToggleContainer.hostWin.powerAnimAllowed && powerToggleContainer.hostWin.visible) : false; ColorAnimation { duration: 800; easing.type: Easing.InOutQuint } }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            opacity: (powerToggleContainer.hostWin && powerToggleContainer.hostWin.currentPower) ? 1.0 : 0.0
            Behavior on opacity { enabled: powerToggleContainer.hostWin ? (powerToggleContainer.hostWin.powerAnimAllowed && powerToggleContainer.hostWin.visible) : false; NumberAnimation { duration: 800; easing.type: Easing.InOutQuint } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.lighter(powerToggleContainer.hostWin ? powerToggleContainer.hostWin.activeColor : ThemeBackend.mauve, 1.15) }
                GradientStop { position: 1.0; color: powerToggleContainer.hostWin ? powerToggleContainer.hostWin.activeColor : ThemeBackend.mauve }
            }
        }

        Text {
            id: pwrIcon
            anchors.centerIn: parent
            font.family: ThemeBackend.fontFamily
            font.pixelSize: powerToggleContainer.s(54)
            scale: 1.0 + ((20.0 / 54.0) - 1.0) * powerToggleContainer.pwrMorph
            color: (powerToggleContainer.hostWin && powerToggleContainer.hostWin.currentPower) ? ThemeBackend.crust : ThemeBackend.subtext0
            text: (powerToggleContainer.hostWin && powerToggleContainer.hostWin.currentPowerPending) ? "󰑮" : ""
            Behavior on color { enabled: powerToggleContainer.hostWin ? (powerToggleContainer.hostWin.powerAnimAllowed && powerToggleContainer.hostWin.visible) : false; ColorAnimation { duration: 800; easing.type: Easing.InOutQuint } }

            RotationAnimation {
                target: pwrIcon
                property: "rotation"
                from: 0; to: 360
                duration: 800
                loops: Animation.Infinite
                running: powerToggleContainer.hostWin ? (powerToggleContainer.hostWin.visible && powerToggleContainer.hostWin.currentPowerPending) : false
                onRunningChanged: { if (!running) pwrIcon.rotation = 0; }
            }
        }

        MouseArea {
            id: pwrMa
            anchors.fill: parent
            enabled: powerToggleContainer.hostWin ? powerToggleContainer.hostWin.visible : false
            hoverEnabled: powerToggleContainer.hostWin ? powerToggleContainer.hostWin.visible : false
            cursorShape: Qt.PointingHandCursor
            onClicked: { if (powerToggleContainer.hostWin) powerToggleContainer.hostWin.toggleActiveModePower(); }
        }
    }
}
