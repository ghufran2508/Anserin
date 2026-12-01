import QtQuick
import "../../../"

Item {
    id: offOrbHost
    property var hostView: null

    anchors.centerIn: parent
    z: 18
    width: (hostView && hostView.isFullscreen) ? 148 : 118
    height: width
    visible: hostView ? (hostView.offOrbOpacity > 0.01) : false
    opacity: hostView ? hostView.offOrbOpacity : 0
    scale: (hostView ? hostView.offOrbScale : 1) * offOrbInteractiveScale

    property real offOrbInteractiveScale: offOrbMa.pressed ? 0.89 : (offOrbMa.containsMouse ? 1.09 : 1.0)
    Behavior on offOrbInteractiveScale {
        NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.5 }
    }

    Rectangle {
        anchors.centerIn: parent
        width: parent.width * 1.38
        height: width; radius: width * 0.5
        opacity: offOrbMa.containsMouse ? 0.58 : 0.34
        Behavior on opacity { NumberAnimation { duration: 180 } }
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0.96, 0.78, 0.46, 0.42) }
            GradientStop { position: 0.52; color: Qt.rgba(0.96, 0.78, 0.46, 0.14) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: parent.width * 1.14
        height: width; radius: width * 0.5
        color: "transparent"
        border.width: 1
        border.color: offOrbMa.containsMouse
            ? Qt.rgba(1.0, 0.90, 0.68, 0.52)
            : Qt.rgba(0.96, 0.80, 0.52, 0.24)
        Behavior on border.color { ColorAnimation { duration: 180 } }
    }

    Rectangle {
        id: offOrbSphere
        anchors.centerIn: parent
        width: (offOrbHost.hostView && offOrbHost.hostView.isFullscreen) ? 116 : 92
        height: width; radius: width * 0.5
        border.width: offOrbMa.containsMouse ? 1.8 : 1.3
        border.color: offOrbMa.containsMouse
            ? Qt.rgba(1.0, 0.92, 0.74, 0.92)
            : Qt.rgba(0.96, 0.80, 0.52, 0.58)
        Behavior on border.color { ColorAnimation { duration: 180 } }

        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: "#1c1814" }
            GradientStop { position: 0.55; color: "#0b0a0e" }
            GradientStop { position: 1.0; color: "#050508" }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top; anchors.topMargin: 6
            width: parent.width * 0.62
            height: parent.height * 0.28
            radius: height * 0.5
            opacity: 0.16
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#fff5df" }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Text {
            anchors.centerIn: parent
            text: (offOrbHost.hostView && offOrbHost.hostView.store && offOrbHost.hostView.store.activeMode === "bt") ? "󰂯" : "󰤨"
            font.family: ThemeBackend.iconFont
            font.pixelSize: (offOrbHost.hostView && offOrbHost.hostView.isFullscreen) ? 46 : 36
            color: offOrbMa.containsMouse ? "#ffffff" : (offOrbHost.hostView ? offOrbHost.hostView.goldBright : "#ffe5b4")
            Behavior on color { ColorAnimation { duration: 160 } }
        }
    }

    MouseArea {
        id: offOrbMa
        anchors.fill: parent
        hoverEnabled: true
        enabled: offOrbHost.hostView ? (offOrbHost.hostView.active && offOrbHost.hostView.entranceReady && offOrbHost.hostView.powerAnimState === "off") : false
        cursorShape: Qt.PointingHandCursor
        onClicked: { if (offOrbHost.hostView) offOrbHost.hostView.requestPowerToggle(); }
    }
}
