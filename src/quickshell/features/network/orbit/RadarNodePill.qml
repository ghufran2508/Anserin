import QtQuick
import QtQuick.Layouts
import "../../../"
import "."

Item {
    id: pillWrap
    property var hostView: null
    required property int index
    required property string uid
    required property string name
    required property int sig
    required property string icon
    required property bool locked
    required property bool saved
    required property bool connected
    required property string lockState
    required property bool isBt
    required property real nx
    required property real ny
    required property real nScale
    required property real nOpacity

    readonly property bool isHovered: hostView ? (hostView.hoveredId === uid && hostView.phase === "idle") : false
    readonly property bool isTarget: hostView ? (hostView.actionTargetId === uid) : false
    readonly property bool showPwdBox: hostView ? (hostView.pwdExpanded && hostView.pwdTargetId === uid) : false
    readonly property color sigCol: NetLook.signalColor(sig)

    x: nx - width / 2
    y: ny - (headerBox.height / 2)
    width: Math.max(96, headerRow.implicitWidth + 24)
    height: pillCard.height
    scale: nScale
    opacity: nOpacity
    z: showPwdBox || isTarget ? 20 : (isHovered ? 12 : (connected ? 8 : 2))

    onWidthChanged: { if (hostView) hostView.updateNodeSize(uid, width, headerBox.height); }
    Component.onCompleted: { if (hostView) hostView.updateNodeSize(uid, width, headerBox.height); }

    Connections {
        target: pillWrap.hostView
        function onFocusPwdRequested(focusUid) {
            if (focusUid === pillWrap.uid && pwdDrawer.visible) {
                inlinePwdInput.forceActiveFocus();
            }
        }
        function onClearPwdRequested(clearUid) {
            if (clearUid === pillWrap.uid) {
                inlinePwdInput.text = "";
            }
        }
    }

    Rectangle {
        id: pillCard
        width: parent.width
        height: cardCol.implicitHeight
        radius: Math.min(ThemeBackend.clampedBorderRadius, 12)
        scale: pillWrap.isHovered ? 1.05 : 1.0
        opacity: (pillWrap.hostView && pillWrap.hostView.phase === "zoomIn" && !pillWrap.isTarget) ? 0.18 : 1.0
        Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        color: {
            if (pillWrap.lockState === "error") return Qt.rgba(ThemeBackend.red.r, ThemeBackend.red.g, ThemeBackend.red.b, 0.18);
            if (pillWrap.connected && pillWrap.hostView) return Qt.rgba(pillWrap.hostView.accentColor.r, pillWrap.hostView.accentColor.g, pillWrap.hostView.accentColor.b, 0.22);
            if (pillWrap.isHovered || pillWrap.isTarget) return ThemeBackend.surface1;
            return Qt.rgba(ThemeBackend.surface0.r, ThemeBackend.surface0.g, ThemeBackend.surface0.b, 0.90);
        }
        border.width: Math.max(0.55, (pillWrap.connected || pillWrap.isHovered || pillWrap.isTarget ? 1.5 : 1.0) / Math.max(1.0, Math.sqrt(pillWrap.hostView ? pillWrap.hostView.camZ : 1.0)))
        border.color: {
            if (pillWrap.lockState === "error") return ThemeBackend.red;
            if (pillWrap.lockState === "unlocked") return ThemeBackend.green;
            if ((pillWrap.isHovered || pillWrap.isTarget) && pillWrap.hostView) return pillWrap.hostView.accentColor;
            if (pillWrap.connected && pillWrap.hostView) return Qt.alpha(pillWrap.hostView.accentColor, 0.72);
            return ThemeBackend.surface2;
        }
        Behavior on color { ColorAnimation { duration: 180 } }
        Behavior on border.color { ColorAnimation { duration: 180 } }

        ColumnLayout {
            id: cardCol
            width: parent.width
            spacing: 0

            Item {
                id: headerBox
                Layout.fillWidth: true
                Layout.preferredHeight: 38

                RowLayout {
                    id: headerRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        visible: pillWrap.isBt || pillWrap.lockState !== "none"
                        text: {
                            if (pillWrap.isBt) return pillWrap.icon !== "" ? pillWrap.icon : "󰂯";
                            if (pillWrap.lockState === "unlocked" || pillWrap.lockState === "saved") return "󰌿";
                            return "󰌾";
                        }
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: 12
                        color: {
                            if (pillWrap.isBt) return (pillWrap.connected && pillWrap.hostView) ? pillWrap.hostView.accentColor : ThemeBackend.subtext0;
                            if (pillWrap.lockState === "error") return ThemeBackend.red;
                            if (pillWrap.lockState === "unlocked") return ThemeBackend.green;
                            if (pillWrap.lockState === "saved") return Qt.alpha(ThemeBackend.teal, 0.85);
                            return ThemeBackend.peach;
                        }
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }

                    Text {
                        text: pillWrap.name
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: 12
                        font.weight: pillWrap.connected ? Font.DemiBold : Font.Medium
                        color: ThemeBackend.text
                    }

                    Text {
                        visible: pillWrap.hostView && pillWrap.hostView.store ? (pillWrap.hostView.store.activeMode !== "bt") : true
                        text: pillWrap.sig + "%"
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        color: pillWrap.sigCol
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: pillWrap.hostView ? (pillWrap.hostView.phase === "idle") : false
                    enabled: pillWrap.hostView ? (pillWrap.hostView.active && pillWrap.hostView.phase === "idle") : false
                    cursorShape: Qt.PointingHandCursor
                    onEntered: {
                        if (pillWrap.hostView && pillWrap.hostView.phase === "idle") {
                            pillWrap.hostView.hoveredId = pillWrap.uid;
                            if (pillWrap.hostView.store) pillWrap.hostView.store.playHoverProfile();
                        }
                    }
                    onExited: {
                        if (pillWrap.hostView && pillWrap.hostView.hoveredId === pillWrap.uid) pillWrap.hostView.hoveredId = "";
                    }
                    onClicked: { if (pillWrap.hostView) pillWrap.hostView.triggerPillClick(pillWrap.uid); }
                }
            }

            Item {
                id: pwdDrawer
                Layout.fillWidth: true
                Layout.preferredHeight: pillWrap.showPwdBox ? 34 : 0
                visible: Layout.preferredHeight > 1
                clip: true

                Behavior on Layout.preferredHeight { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    anchors.bottomMargin: 6
                    radius: 7
                    color: ThemeBackend.crust
                    border.width: Math.max(0.45, 0.9 / Math.max(1.0, Math.sqrt(pillWrap.hostView ? pillWrap.hostView.camZ : 1.0)))
                    border.color: (inlinePwdInput.activeFocus && pillWrap.hostView) ? pillWrap.hostView.accentColor : ThemeBackend.surface2

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 7
                        anchors.rightMargin: 4
                        spacing: 4

                        TextInput {
                            id: inlinePwdInput
                            Layout.fillWidth: true
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: 10
                            color: ThemeBackend.text
                            selectionColor: pillWrap.hostView ? Qt.alpha(pillWrap.hostView.accentColor, 0.35) : Qt.alpha(ThemeBackend.mauve, 0.35)
                            echoMode: TextInput.Password
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            onTextEdited: Sounds.playSfx("reusables/input/type.wav", 0.25)
                            onAccepted: { if (pillWrap.hostView) pillWrap.hostView.submitInlinePassword(pillWrap.uid, text); }
                            Keys.onEscapePressed: { if (pillWrap.hostView) pillWrap.hostView.cancelZoomPrompt(); }

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: inlinePwdInput.text.length === 0
                                text: "Password..."
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: 10
                                color: ThemeBackend.overlay1
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 18
                            Layout.preferredHeight: 18
                            radius: 5
                            color: pillWrap.hostView ? (joinMa.containsMouse ? pillWrap.hostView.accentColor : Qt.alpha(pillWrap.hostView.accentColor, 0.82)) : ThemeBackend.mauve

                            Text {
                                anchors.centerIn: parent
                                text: (pillWrap.hostView && pillWrap.hostView.checkingPwdId !== "") ? "󰑮" : "󰁔"
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: 10
                                color: ThemeBackend.crust
                                RotationAnimation on rotation {
                                    running: pillWrap.hostView ? (pillWrap.hostView.checkingPwdId !== "") : false
                                    from: 0; to: 360; duration: 800; loops: Animation.Infinite
                                    onRunningChanged: if (!running) parent.rotation = 0
                                }
                            }

                            MouseArea {
                                id: joinMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { if (pillWrap.hostView) pillWrap.hostView.submitInlinePassword(pillWrap.uid, inlinePwdInput.text); }
                            }
                        }
                    }
                }
            }
        }
    }
}
