import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../"
import "../../ui"
import "."

Item {
    id: coreContainer
    property var hostWin: null
    property var orbitBox: null
    property int coreIndex: 0

    function s(v) { return hostWin ? hostWin.s(v) : Scaler.s(v); }

    property var myDevice: hostWin ? hostWin.currentCores[coreIndex] : null

    property bool isPrimary: coreIndex === 0
    property bool hasDevice: myDevice !== null && myDevice !== undefined
    property bool isReallyActive: hostWin ? (hostWin.currentPower && (hasDevice || (isPrimary && hostWin.activeCoreCount === 0))) : false

    property real activeTransition: isReallyActive ? 1.0 : 0.0
    property real coreIntroStart: hostWin ? (0.10 + (hostWin.coreVisualIndices[coreIndex] * 0.04)) : 0.10
    property real coreIntroProg: hostWin ? hostWin.easeBack(hostWin.animWin(hostWin.introState, coreIntroStart, coreIntroStart + 0.22)) : 1.0

    Behavior on activeTransition {
        enabled: coreContainer.hostWin ? (coreContainer.hostWin.visible && coreContainer.hostWin.introState >= 0.3) : false
        NumberAnimation { duration: 1400; easing.type: Easing.OutExpo }
    }

    property real multiShift: hostWin ? ((hostWin.activeMode === "wifi" || hostWin.activeMode === "eth") ? 0.0 : hostWin.multiTransitionState) : 0.0

    width: hostWin ? (hostWin.currentPower ? (s(170) - (s(25) * multiShift) - (s(12) * Math.max(0, hostWin.smoothedActiveCoreCount - 2))) : s(140)) : s(140)
    height: width

    property real myBaseAngle: hostWin ? ((hostWin.coreVisualIndices[coreIndex] / Math.max(1, hostWin.activeCoreCount)) * Math.PI * 2) : 0
    property real animatedBaseAngle: myBaseAngle
    Behavior on animatedBaseAngle { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; NumberAnimation { duration: 1000; easing.type: Easing.InOutExpo } }

    property real coreOrbitAngle: (hostWin ? hostWin.globalOrbitAngle * 1.5 : 0) + animatedBaseAngle

    property real myOrbitRadiusX: s(150) + (hostWin && hostWin.activeCoreCount > 2 ? s(15) : 0)
    property real myOrbitRadiusY: s(90) + (hostWin && hostWin.activeCoreCount > 2 ? s(12) : 0)

    x: (hostWin && orbitBox) ? (hostWin.activeMode === "eth" ? (orbitBox.width / 2 - width / 2) : ((orbitBox.width / 2 - width / 2) + (Math.cos(coreOrbitAngle) * myOrbitRadiusX * multiShift * activeTransition))) : 0
    y: (hostWin && orbitBox) ? (hostWin.activeMode === "eth" ? (orbitBox.height / 2 - height / 2) : ((orbitBox.height / 2 - height / 2) + (Math.sin(coreOrbitAngle) * myOrbitRadiusY * multiShift * activeTransition))) : 0

    opacity: activeTransition * (hostWin ? hostWin.easeOut(hostWin.animWin(hostWin.introState, coreIntroStart, coreIntroStart + 0.22)) : 1.0)
    scale: centralCore.bumpScale * (0.8 + 0.2 * activeTransition) * coreIntroProg
    visible: opacity > 0.01

    property string myId: (myDevice && hostWin) ? (hostWin.activeMode === "wifi" ? (myDevice.ssid || "") : (hostWin.activeMode === "eth" ? (myDevice.id || "") : (myDevice.mac || ""))) : "unknown"
    property bool isMyDisconnecting: hostWin ? !!hostWin.disconnectingDevices[myId] : false

    property bool showScanning: hostWin ? (isPrimary && hostWin.currentPower && !hostWin.currentConn && hostWin.pendingWifiId === "" && hostWin.activeMode !== "eth") : false
    property bool showConnected: hostWin ? (hostWin.currentConn && hasDevice && hostWin.pendingWifiId === "") : false
    property bool showPassword: hostWin ? (isPrimary && hostWin.pendingWifiId !== "" && hostWin.activeMode === "wifi") : false
    property bool showEthDisconnected: hostWin ? (isPrimary && hostWin.currentPower && !hostWin.currentConn && hostWin.activeMode === "eth") : false

    MultiEffect {
        source: centralCore
        anchors.fill: centralCore
        shadowEnabled: coreContainer.hostWin ? (coreContainer.hostWin.visible && coreContainer.hostWin.currentPower) : false
        shadowColor: "#000000"
        shadowOpacity: (coreContainer.hostWin && coreContainer.hostWin.currentPower) ? 0.5 : 0.0
        shadowBlur: 1.2
        shadowVerticalOffset: coreContainer.s(5)
        z: -1
        Behavior on shadowOpacity { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; NumberAnimation { duration: 600 } }
    }

    Rectangle {
        id: centralCore
        anchors.fill: parent
        radius: width / 2

        property real disconnectFill: 0.0
        property bool disconnectTriggered: false
        property real flashOpacity: 0.0
        property real bumpScale: 1.0
        property bool isDangerState: coreMa.containsMouse || disconnectFill > 0 || coreContainer.isMyDisconnecting

        SequentialAnimation on bumpScale {
            id: coreBumpAnim
            running: false
            NumberAnimation { to: 1.15; duration: 200; easing.type: Easing.OutBack }
            NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.OutQuint }
        }

        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop {
                position: 0.0
                color: {
                    if (!coreContainer.hostWin || !coreContainer.hostWin.currentPower) return ThemeBackend.mantle;
                    if (coreContainer.isMyDisconnecting) return ThemeBackend.surface0;
                    if (centralCore.isDangerState && coreContainer.hostWin.currentConn && !coreContainer.showPassword) return Qt.tint(Qt.lighter(coreContainer.hostWin.activeColor, 1.15), Qt.rgba(ThemeBackend.red.r, ThemeBackend.red.g, ThemeBackend.red.b, 0.75));
                    return (coreContainer.hostWin.currentConn || coreContainer.showPassword) ? Qt.lighter(coreContainer.hostWin.activeColor, 1.15) : ThemeBackend.surface0;
                }
                Behavior on color { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; ColorAnimation { duration: 300 } }
            }
            GradientStop {
                position: 1.0
                color: {
                    if (!coreContainer.hostWin || !coreContainer.hostWin.currentPower) return ThemeBackend.crust;
                    if (coreContainer.isMyDisconnecting) return ThemeBackend.base;
                    if (centralCore.isDangerState && coreContainer.hostWin.currentConn && !coreContainer.showPassword) return Qt.tint(coreContainer.hostWin.activeColor, Qt.rgba(ThemeBackend.red.r, ThemeBackend.red.g, ThemeBackend.red.b, 0.75));
                    return (coreContainer.hostWin.currentConn || coreContainer.showPassword) ? coreContainer.hostWin.activeColor : ThemeBackend.base;
                }
                Behavior on color { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; ColorAnimation { duration: 300 } }
            }
        }

        border.color: {
            if (!coreContainer.hostWin || !coreContainer.hostWin.currentPower) return ThemeBackend.crust;
            if (coreContainer.isMyDisconnecting) return ThemeBackend.surface0;
            if (centralCore.isDangerState && coreContainer.hostWin.currentConn && !coreContainer.showPassword) return Qt.tint(Qt.lighter(coreContainer.hostWin.activeColor, 1.1), Qt.rgba(ThemeBackend.red.r, ThemeBackend.red.g, ThemeBackend.red.b, 0.45));
            return (coreContainer.hostWin.currentConn || coreContainer.showPassword) ? Qt.lighter(coreContainer.hostWin.activeColor, 1.1) : ThemeBackend.surface1;
        }
        border.width: coreContainer.s(2)
        Behavior on border.color { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; ColorAnimation { duration: 300 } }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "#ffffff"
            opacity: centralCore.flashOpacity
            PropertyAnimation on opacity { id: coreFlashAnim; to: 0; duration: 500; easing.type: Easing.OutExpo }
        }

        FluidWave {
            id: coreWave
            anchors.fill: parent
            visible: coreContainer.hostWin ? (coreContainer.hostWin.visible && centralCore.disconnectFill > 0) : false
            opacity: 0.95

            property real wavePhase: 0.0
            NumberAnimation on wavePhase {
                running: coreContainer.hostWin ? (coreContainer.hostWin.visible && centralCore.disconnectFill > 0.0 && centralCore.disconnectFill < 1.0) : false
                loops: Animation.Infinite
                from: 0; to: Math.PI * 2; duration: 800
            }

            radius: width / 2
            fillLevel: centralCore.disconnectFill
            waveAmp: centralCore.disconnectFill < 0.99 ? (coreContainer.s(10) * Math.sin(centralCore.disconnectFill * Math.PI)) : 0
            phase: wavePhase
            vertical: 1.0
            color1: ThemeBackend.surface2
            color2: ThemeBackend.crust
        }

        Rectangle {
            anchors.centerIn: parent
            width: parent.width + coreContainer.s(30)
            height: width
            radius: width / 2
            color: (coreContainer.hostWin && centralCore.isDangerState && coreContainer.hostWin.currentConn && !coreContainer.showPassword) ? ThemeBackend.red : (coreContainer.hostWin ? coreContainer.hostWin.activeColor : ThemeBackend.mauve)
            opacity: (coreContainer.hostWin && (coreContainer.hostWin.currentConn || coreContainer.showPassword) && !coreContainer.isMyDisconnecting) ? (centralCore.isDangerState && !coreContainer.showPassword ? 0.45 : 0.15) : 0.0
            z: -1
            Behavior on color { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; ColorAnimation { duration: 200 } }
            Behavior on opacity { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; NumberAnimation { duration: 300 } }

            SequentialAnimation on scale {
                loops: Animation.Infinite; running: coreContainer.hostWin ? (coreContainer.hostWin.visible && (coreContainer.hostWin.currentConn || coreContainer.showPassword)) : false
                NumberAnimation { to: 1.1; duration: 2000; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 2000; easing.type: Easing.InOutSine }
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: parent.width + coreContainer.s(12)
            height: width
            radius: width / 2
            color: "transparent"
            border.color: (centralCore.isDangerState && !coreContainer.showPassword) ? ThemeBackend.red : (coreContainer.hostWin ? coreContainer.hostWin.activeColor : ThemeBackend.mauve)
            border.width: coreContainer.s(2)
            z: -2

            property real pulseOp: 0.0
            property real pulseSc: 1.0
            opacity: (coreContainer.hostWin && (coreContainer.hostWin.currentConn || coreContainer.showPassword) && coreContainer.hostWin.showInfoView && coreContainer.hostWin.currentPower && !coreContainer.isMyDisconnecting) ? pulseOp : 0.0
            scale: pulseSc

            Timer {
                interval: 45
                running: coreContainer.hostWin ? (coreContainer.hostWin.visible && parent.opacity > 0.01) : false
                repeat: true
                onTriggered: {
                    var time = Date.now() / 1000;
                    parent.pulseOp = 0.3 + Math.sin(time * 2.5) * 0.15;
                    parent.pulseSc = 1.02 + Math.cos(time * 3.0) * 0.02;
                }
            }
        }

        Item {
            anchors.fill: parent
            opacity: coreContainer.showScanning ? 1.0 : 0.0
            visible: opacity > 0.01
            Behavior on opacity { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; NumberAnimation { duration: 400 } }

            Repeater {
                model: 3
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.4; height: width; radius: width / 2
                    color: "transparent"
                    border.color: coreContainer.hostWin ? coreContainer.hostWin.activeColor : ThemeBackend.mauve; border.width: coreContainer.s(2)
                    SequentialAnimation on scale {
                        running: coreContainer.hostWin ? (coreContainer.hostWin.visible && coreContainer.showScanning) : false; loops: Animation.Infinite
                        PauseAnimation { duration: index * 400 }
                        NumberAnimation { from: 1.0; to: 2.5; duration: 2000; easing.type: Easing.OutSine }
                    }
                    SequentialAnimation on opacity {
                        running: coreContainer.hostWin ? (coreContainer.hostWin.visible && coreContainer.showScanning) : false; loops: Animation.Infinite
                        PauseAnimation { duration: index * 400 }
                        NumberAnimation { from: 0.8; to: 0.0; duration: 2000; easing.type: Easing.OutSine }
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                font.family: ThemeBackend.fontFamily
                font.pixelSize: coreContainer.s(40) - (coreContainer.s(12) * coreContainer.multiShift)
                color: coreContainer.hostWin ? coreContainer.hostWin.activeColor : ThemeBackend.mauve
                text: coreContainer.hostWin ? (coreContainer.hostWin.activeMode === "wifi" ? "󰤨" : (coreContainer.hostWin.activeMode === "eth" ? "󰈀" : "󰂯")) : "󰤨"
                SequentialAnimation on opacity {
                    running: coreContainer.hostWin ? (coreContainer.hostWin.visible && coreContainer.showScanning) : false; loops: Animation.Infinite
                    NumberAnimation { to: 0.5; duration: 1000; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 1000; easing.type: Easing.InOutSine }
                }
            }
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: coreContainer.s(8)
            visible: coreContainer.showEthDisconnected
            opacity: visible ? 1.0 : 0.0
            Behavior on opacity { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; NumberAnimation { duration: 300 } }
            Text { Layout.alignment: Qt.AlignHCenter; font.family: ThemeBackend.fontFamily; font.pixelSize: coreContainer.s(40); color: ThemeBackend.overlay0; text: "󰈂" }
            Text {
                Layout.alignment: Qt.AlignHCenter; font.family: ThemeBackend.fontFamily; font.weight: Font.Bold; font.pixelSize: coreContainer.s(13); color: ThemeBackend.overlay0
                text: (coreContainer.hostWin && coreContainer.hostWin.currentPowerPending) ? (coreContainer.hostWin.expectedEthPower === "on" ? (I18n.t("network.status.powering_on") || "Powering on...") : (I18n.t("network.status.powering_off") || "Powering off...")) : (I18n.t("network.status.disconnected") || "Disconnected")
            }
        }

        Item {
            id: pwdLayer
            anchors.fill: parent
            opacity: coreContainer.showPassword ? 1.0 : 0.0
            visible: opacity > 0.01
            scale: coreContainer.showPassword ? 1.0 : 0.8
            Behavior on scale { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
            Behavior on opacity { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; NumberAnimation { duration: 300; easing.type: Easing.OutSine } }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: coreContainer.s(6)

                Text { Layout.alignment: Qt.AlignHCenter; font.family: ThemeBackend.fontFamily; font.pixelSize: coreContainer.s(28); color: ThemeBackend.crust; text: "󰤨" }

                Text {
                    Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: pwdLayer.width - coreContainer.s(30)
                    font.family: ThemeBackend.fontFamily; font.weight: Font.Bold; font.pixelSize: coreContainer.s(12)
                    color: ThemeBackend.crust; text: coreContainer.hostWin ? coreContainer.hostWin.pendingWifiSsid : ""; elide: Text.ElideRight
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: pwdLayer.width - coreContainer.s(30); height: coreContainer.s(32)
                    radius: ThemeBackend.borderRadius
                    color: ThemeBackend.surface0
                    border.color: wifiPasswordField.activeFocus ? ThemeBackend.crust : "transparent"
                    border.width: 1
                    Behavior on border.color { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; ColorAnimation { duration: 200 } }

                    TextInput {
                        id: wifiPasswordField
                        anchors.fill: parent
                        anchors.leftMargin: coreContainer.s(12); anchors.rightMargin: coreContainer.s(12)
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: ThemeBackend.fontFamily; font.pixelSize: coreContainer.s(12); color: ThemeBackend.text
                        echoMode: TextInput.Password; clip: true
                        onAccepted: {
                            if (text.trim() !== "" && coreContainer.hostWin) {
                                coreContainer.hostWin.connectDevice(coreContainer.hostWin.activeMode, coreContainer.hostWin.pendingWifiId, coreContainer.hostWin.pendingWifiSsid, text);
                                coreContainer.hostWin.pendingWifiId = ""; coreContainer.hostWin.pendingWifiSsid = ""; text = "";
                                coreContainer.hostWin.forceActiveFocus();
                            }
                        }
                        Keys.onEscapePressed: {
                            if (coreContainer.hostWin) {
                                coreContainer.hostWin.pendingWifiId = ""; coreContainer.hostWin.pendingWifiSsid = ""; text = "";
                                coreContainer.hostWin.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            Timer { id: deferFocusTimer; interval: 50; onTriggered: wifiPasswordField.forceActiveFocus() }
            onVisibleChanged: { if (visible) { wifiPasswordField.text = ""; deferFocusTimer.start(); } }
        }

        Item {
            id: showConnectedItem
            anchors.fill: parent
            opacity: coreContainer.showConnected ? 1.0 : 0.0
            visible: opacity > 0.01
            scale: coreContainer.showConnected ? 1.0 : 0.95
            Behavior on scale { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            Behavior on opacity { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; NumberAnimation { duration: 300; easing.type: Easing.OutSine } }

            readonly property string iconGlyph: coreContainer.isMyDisconnecting ? "" : (coreMa.containsMouse ? (coreContainer.hostWin && coreContainer.hostWin.activeMode === "wifi" ? "󰖪" : (coreContainer.hostWin && coreContainer.hostWin.activeMode === "eth" ? "󰈂" : "󰂲")) : (coreContainer.myDevice ? (coreContainer.myDevice.icon || (coreContainer.hostWin && coreContainer.hostWin.activeMode === "wifi" ? "󰤨" : (coreContainer.hostWin && coreContainer.hostWin.activeMode === "eth" ? "󰈀" : "󰂯"))) : ""))
            readonly property string devNameText: (coreContainer.myDevice && coreContainer.hostWin) ? (coreContainer.hostWin.activeMode === "wifi" ? (coreContainer.myDevice.ssid || "") : (coreContainer.myDevice.name || "")) : ""
            readonly property string statusText: coreContainer.isMyDisconnecting ? (I18n.t("network.status.disconnecting") || "Disconnecting...") : (centralCore.disconnectFill > 0.01 ? (I18n.t("network.status.hold") || "Hold to Disconnect") : (I18n.t("network.status.connected") || "Connected"))

            ColumnLayout {
                id: baseCoreText
                anchors.centerIn: parent
                spacing: coreContainer.s(3)

                Text {
                    id: coreIconText
                    Layout.alignment: Qt.AlignHCenter
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: coreContainer.s(40) - (coreContainer.s(12) * coreContainer.multiShift)
                    color: coreContainer.isMyDisconnecting ? ThemeBackend.overlay1 : ThemeBackend.crust
                    text: showConnectedItem.iconGlyph
                    Behavior on color { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; ColorAnimation { duration: 200 } }
                }
                NetworkLoadingDots { hostWin: coreContainer.hostWin; Layout.alignment: Qt.AlignHCenter; visible: coreContainer.isMyDisconnecting; dotCol: ThemeBackend.overlay1 }
                Text {
                    id: coreNameText
                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: coreContainer.s(130) - (coreContainer.s(40) * coreContainer.multiShift)
                    horizontalAlignment: Text.AlignHCenter
                    font.family: ThemeBackend.fontFamily; font.weight: Font.Black
                    font.pixelSize: coreContainer.s(14) - (coreContainer.s(3) * coreContainer.multiShift)
                    color: coreContainer.isMyDisconnecting ? ThemeBackend.overlay1 : ThemeBackend.crust
                    text: showConnectedItem.devNameText
                    elide: Text.ElideRight
                    Behavior on color { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; ColorAnimation { duration: 200 } }
                }
                Text {
                    id: coreStatusText
                    Layout.alignment: Qt.AlignHCenter
                    font.family: ThemeBackend.fontFamily; font.weight: Font.Bold; font.pixelSize: coreContainer.s(10)
                    color: coreContainer.isMyDisconnecting ? ThemeBackend.overlay1 : (coreMa.containsMouse ? ThemeBackend.crust : "#99000000")
                    text: showConnectedItem.statusText
                    Behavior on color { enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false; ColorAnimation { duration: 200 } }
                }
            }

            Item {
                id: waveClipItem
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                property real clipWaveAmp: coreContainer.s(10) * Math.sin(centralCore.disconnectFill * Math.PI)
                property real clipPhaseOffset: Math.sin(coreWave.wavePhase) - Math.cos(coreWave.wavePhase)
                property real clipCenterOffset: centralCore.disconnectFill > 0.01 && centralCore.disconnectFill < 0.99 ? 0.375 * clipWaveAmp * clipPhaseOffset : 0
                height: Math.max(0, Math.min(parent.height, (parent.height * centralCore.disconnectFill) + clipCenterOffset))
                clip: true
                visible: centralCore.disconnectFill > 0

                ColumnLayout {
                    spacing: coreContainer.s(3)
                    x: waveClipItem.width / 2 - width / 2
                    y: (centralCore.height / 2) - (height / 2) - (centralCore.height - waveClipItem.height)

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: coreContainer.s(40) - (coreContainer.s(12) * coreContainer.multiShift)
                        color: ThemeBackend.text
                        text: showConnectedItem.iconGlyph
                    }
                    NetworkLoadingDots { hostWin: coreContainer.hostWin; Layout.alignment: Qt.AlignHCenter; visible: coreContainer.isMyDisconnecting; dotCol: ThemeBackend.text }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.maximumWidth: coreContainer.s(130) - (coreContainer.s(40) * coreContainer.multiShift)
                        horizontalAlignment: Text.AlignHCenter
                        font.family: ThemeBackend.fontFamily; font.weight: Font.Black
                        font.pixelSize: coreContainer.s(14) - (coreContainer.s(3) * coreContainer.multiShift)
                        color: ThemeBackend.text
                        text: showConnectedItem.devNameText
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        font.family: ThemeBackend.fontFamily; font.weight: Font.Bold; font.pixelSize: coreContainer.s(10)
                        color: ThemeBackend.text
                        text: showConnectedItem.statusText
                    }
                }
            }
        }

        MouseArea {
            id: coreMa
            anchors.fill: parent
            enabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false
            hoverEnabled: coreContainer.hostWin ? coreContainer.hostWin.visible : false
            cursorShape: (coreContainer.hostWin && coreContainer.hostWin.currentConn && !coreContainer.isMyDisconnecting && !coreContainer.showPassword) ? Qt.PointingHandCursor : Qt.ArrowCursor

            onEntered: {
                if (coreContainer.hostWin && coreContainer.hostWin.currentConn && !coreContainer.showPassword) {
                    coreContainer.hostWin.disconnectHoverCount++;
                }
            }
            onExited: {
                if (coreContainer.hostWin && coreContainer.hostWin.currentConn && !coreContainer.showPassword) {
                    coreContainer.hostWin.disconnectHoverCount = Math.max(0, coreContainer.hostWin.disconnectHoverCount - 1);
                }
            }

            onPressed: {
                if (coreContainer.hostWin && coreContainer.hostWin.currentConn && !coreContainer.isMyDisconnecting && !centralCore.disconnectTriggered && !coreContainer.showPassword) {
                    coreDrainAnim.stop();
                    coreFillAnim.start();
                }
            }
            onReleased: {
                if (!centralCore.disconnectTriggered && !coreContainer.isMyDisconnecting && !coreContainer.showPassword) {
                    coreFillAnim.stop();
                    coreDrainAnim.start();
                }
            }
        }

        NumberAnimation {
            id: coreFillAnim
            target: centralCore
            property: "disconnectFill"
            to: 1.0
            duration: 800 * (1.0 - centralCore.disconnectFill)
            easing.type: Easing.InSine
            onFinished: {
                if (!coreMa.pressed || !coreContainer.hostWin) {
                    centralCore.disconnectFill = 0.0;
                    return;
                }

                centralCore.disconnectTriggered = true;
                centralCore.flashOpacity = 0.6;
                coreFlashAnim.start();
                coreBumpAnim.start();

                Sounds.playSfx("network/disconnect.wav");
                coreContainer.hostWin.triggerCoreDisconnect(coreContainer.myId);

                centralCore.disconnectFill = 0.0;
                centralCore.disconnectTriggered = false;
            }
        }

        NumberAnimation {
            id: coreDrainAnim
            target: centralCore
            property: "disconnectFill"
            to: 0.0
            duration: 1500 * centralCore.disconnectFill
            easing.type: Easing.OutQuad
        }
    }
}
