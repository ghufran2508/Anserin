import QtQuick
import QtQuick.Layouts
import "../../"
import "../../ui"
import "."

Item {
    id: toolbar
    property var hostWin: null
    z: 30

    function s(v) { return hostWin ? hostWin.s(v) : Scaler.s(v); }

    function closePopups() {
        micDropdown.showMenu = false;
        backendDropdown.showMenu = false;
        deskAudio.sliderOpen = false;
        micAudio.sliderOpen = false;
    }

    property real totalHeight: s(120)
    property bool fitsOutsideBottom: hostWin ? ((hostWin.selY + hostWin.selH + totalHeight + s(15)) <= hostWin.height) : true

    property bool shouldShow: hostWin ? (hostWin.hasSelection && !hostWin.isSelecting && !hostWin.isScanningQr && !hostWin.showQrPopup) : false
    opacity: (hostWin && !hostWin.isRefreezing && shouldShow && !hostWin.isSelecting) ? 1.0 : 0.0
    Behavior on opacity {
        enabled: toolbar.hostWin ? (toolbar.hostWin.animateChanges && !toolbar.hostWin.isSelecting && !toolbar.hostWin.isRefreezing) : false
        NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
    }
    visible: opacity > 0

    width: toolbarRow.width + s(20)
    height: totalHeight

    x: hostWin ? Math.max(s(10), Math.min((parent ? parent.width : hostWin.width) - width - s(10), hostWin.selX + (hostWin.selW / 2) - (width / 2))) : 0
    y: {
        if (!hostWin) return 0;
        if (fitsOutsideBottom) return hostWin.selY + hostWin.selH + s(15);
        return (hostWin.selY - height - s(15)) >= 0 ? (hostWin.selY - height - s(15)) : (hostWin.height - height - s(15));
    }

    Rectangle {
        anchors.fill: parent
        color: ThemeBackend.liquidGlass ? "transparent" : ThemeBackend.base
        WallpaperBlur { anchors.fill: parent; radius: parent.radius; z: -1 }
        border.color: Qt.rgba(ThemeBackend.text.r, ThemeBackend.text.g, ThemeBackend.text.b, 0.08)
        border.width: toolbar.s(1)
        radius: ThemeBackend.borderRadius

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
        }
    }

    ScreenshotBackendMenu {
        id: backendDropdown
        hostWin: toolbar.hostWin
        toolbarItem: toolbar
        toolbarRowItem: toolbarRow
        anchorWrapItem: backendWrap
    }

    ScreenshotMicMenu {
        id: micDropdown
        hostWin: toolbar.hostWin
        toolbarItem: toolbar
        toolbarRowItem: toolbarRow
        anchorWrapItem: micAudioWrap
    }

    Row {
        id: toolbarRow
        anchors.top: parent.top
        anchors.topMargin: toolbar.s(10)
        anchors.horizontalCenter: parent.horizontalCenter
        height: toolbar.s(36)
        spacing: 0

        ScreenshotAnimWrap {
            hostWin: toolbar.hostWin
            isShown: toolbar.hostWin ? !toolbar.hostWin.modeLocked : true
            contentWidth: toolbar.s(110)

            Switch {
                id: modeSwitch
                width: toolbar.s(110)
                height: toolbar.s(36)
                options: ["󰄄", ""]
                currentIndex: (toolbar.hostWin && toolbar.hostWin.isVideoMode) ? 1 : 0
                accentColor: ThemeBackend.mauve
                baseColor: ThemeBackend.surface0
                textColor: ThemeBackend.text
                activeTextColor: ThemeBackend.crust
                cornerRadius: ThemeBackend.borderRadius
                fontPixelSize: toolbar.s(16)

                Connections {
                    target: toolbar.hostWin
                    function onIsVideoModeChanged() {
                        modeSwitch.currentIndex = toolbar.hostWin.isVideoMode ? 1 : 0;
                    }
                }

                onValueChanged: function(index, value) {
                    if (toolbar.hostWin) toolbar.hostWin.isVideoMode = (index === 1);
                }
                onToggled: function(index) {
                    if (toolbar.hostWin) toolbar.hostWin.isVideoMode = (index === 1);
                }
            }
        }

        ScreenshotAnimWrap {
            id: backendWrap
            hostWin: toolbar.hostWin
            isShown: toolbar.hostWin ? toolbar.hostWin.isVideoMode : false
            contentWidth: toolbar.s(136)

            Rectangle {
                id: backendBtn
                width: toolbar.s(136)
                height: toolbar.s(36)
                radius: ThemeBackend.borderRadius
                color: (tileGlass1.active ? "transparent" : backendDropdown.showMenu ? ThemeBackend.surface1 : (backendMa.containsMouse ? ThemeBackend.surface1 : ThemeBackend.surface0))
                GlassFill { id: tileGlass1; anchors.fill: parent; radius: parent.radius; tintColor: ThemeBackend.surface0; tintAmount: ThemeBackend.glassTint; sharp: true; frost: ThemeBackend.glassFrost; rim: 0.9; z: -1 }
                border.color: Qt.rgba(ThemeBackend.text.r, ThemeBackend.text.g, ThemeBackend.text.b, 0.08)
                border.width: toolbar.s(1)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: toolbar.s(10)
                    anchors.rightMargin: toolbar.s(10)
                    spacing: toolbar.s(6)

                    Text {
                        text: (toolbar.hostWin && toolbar.hostWin.videoBackend === "wf-recorder") ? "󰕧" : "󰢮"
                        font.family: "Iosevka Nerd Font"
                        font.pixelSize: toolbar.s(15)
                        color: ThemeBackend.mauve
                        verticalAlignment: Text.AlignVCenter
                    }

                    Text {
                        Layout.fillWidth: true
                        text: (toolbar.hostWin && toolbar.hostWin.videoBackend === "wf-recorder") ? "WF-Recorder" : "GPU Recorder"
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: toolbar.s(11)
                        font.weight: Font.DemiBold
                        color: ThemeBackend.text
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                    }

                    Text {
                        text: toolbar.fitsOutsideBottom ? (backendDropdown.showMenu ? "󰅃" : "󰅀") : (backendDropdown.showMenu ? "󰅀" : "󰅃")
                        font.family: "Iosevka Nerd Font"
                        font.pixelSize: toolbar.s(13)
                        color: backendDropdown.showMenu ? ThemeBackend.mauve : ThemeBackend.subtext0
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                MouseArea {
                    id: backendMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        micDropdown.showMenu = false;
                        backendDropdown.showMenu = !backendDropdown.showMenu;
                    }
                }
            }
        }

        ScreenshotAnimWrap {
            id: deskAudioWrap
            hostWin: toolbar.hostWin
            isShown: toolbar.hostWin ? toolbar.hostWin.isVideoMode : false
            contentWidth: deskAudio.sliderOpen ? toolbar.s(174) : toolbar.s(36)

            ScreenshotAudioControl {
                id: deskAudio
                hostWin: toolbar.hostWin
                fitsOutsideBottom: toolbar.fitsOutsideBottom
                anchors.fill: parent
                iconOn: "󰓃"; iconOff: "󰓄"
                volumeValue: toolbar.hostWin ? toolbar.hostWin.deskVol : 1.0
                mutedValue: toolbar.hostWin ? toolbar.hostWin.deskMute : false
                onVolumeUpdate: (v) => { if (toolbar.hostWin) { toolbar.hostWin.deskVol = v; toolbar.hostWin.saveAudioPrefs(); } }
                onMuteUpdate: (m) => { if (toolbar.hostWin) { toolbar.hostWin.deskMute = m; toolbar.hostWin.saveAudioPrefs(); } }
                onToggleSlider: deskAudio.sliderOpen = !deskAudio.sliderOpen
            }
        }

        ScreenshotAnimWrap {
            id: micAudioWrap
            hostWin: toolbar.hostWin
            isShown: toolbar.hostWin ? toolbar.hostWin.isVideoMode : false
            contentWidth: micAudio.sliderOpen ? toolbar.s(214) : toolbar.s(76)

            ScreenshotAudioControl {
                id: micAudio
                hostWin: toolbar.hostWin
                fitsOutsideBottom: toolbar.fitsOutsideBottom
                menuOpen: micDropdown.showMenu
                anchors.fill: parent
                iconOn: "󰍬"; iconOff: "󰍭"; hasDropdown: true
                volumeValue: toolbar.hostWin ? toolbar.hostWin.micVol : 0
                mutedValue: toolbar.hostWin ? toolbar.hostWin.micMute : true
                zeroIsOff: false
                onVolumeUpdate: (v) => { if (toolbar.hostWin) toolbar.hostWin.setMicVolume(v); }
                onMuteUpdate: (m) => { if (toolbar.hostWin) toolbar.hostWin.setMicMute(m); }
                onToggleSlider: micAudio.sliderOpen = !micAudio.sliderOpen
                onDropdownClicked: {
                    backendDropdown.showMenu = false;
                    micDropdown.showMenu = !micDropdown.showMenu;
                }
            }
        }

        ScreenshotAnimWrap {
            hostWin: toolbar.hostWin
            isShown: toolbar.hostWin ? !toolbar.hostWin.isVideoMode : true
            contentWidth: toolbar.s(36)
            IconButton { size: toolbar.s(36); cornerRadius: ThemeBackend.borderRadius; buttonIcon: "󰏫"; iconFontSize: toolbar.s(18); accentColor: ThemeBackend.surface0; textColor: ThemeBackend.text; onClicked: { if (toolbar.hostWin) toolbar.hostWin.executeCapture(true, false); } }
        }

        ScreenshotAnimWrap {
            hostWin: toolbar.hostWin
            isShown: toolbar.hostWin ? !toolbar.hostWin.isVideoMode : true
            contentWidth: toolbar.s(36)
            IconButton { size: toolbar.s(36); cornerRadius: ThemeBackend.borderRadius; buttonIcon: "⿻"; iconFontSize: toolbar.s(18); accentColor: ThemeBackend.surface0; textColor: ThemeBackend.text; onClicked: { if (toolbar.hostWin) toolbar.hostWin.performQrScan(); } }
        }

        // read the text in the selection and copy it (src/scripts/ocr.sh)
        ScreenshotAnimWrap {
            hostWin: toolbar.hostWin
            isShown: toolbar.hostWin ? !toolbar.hostWin.isVideoMode : true
            contentWidth: toolbar.s(36)
            IconButton { size: toolbar.s(36); cornerRadius: ThemeBackend.borderRadius; buttonIcon: "󱄽"; iconFontSize: toolbar.s(18); accentColor: ThemeBackend.surface0; textColor: ThemeBackend.text; onClicked: { if (toolbar.hostWin) toolbar.hostWin.performOcr(); } }
        }

        ScreenshotAnimWrap {
            hostWin: toolbar.hostWin
            isShown: toolbar.hostWin ? !toolbar.hostWin.isVideoMode : true
            contentWidth: toolbar.s(36)
            IconButton { size: toolbar.s(36); cornerRadius: ThemeBackend.borderRadius; buttonIcon: (toolbar.hostWin && toolbar.hostWin.isMaximized) ? "" : ""; iconFontSize: toolbar.s(18); accentColor: ThemeBackend.surface0; textColor: ThemeBackend.text; onClicked: { if (toolbar.hostWin) toolbar.hostWin.toggleMaximize(); } }
        }

        Item {
            width: toolbar.s(36); height: parent.height
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                size: toolbar.s(36); cornerRadius: ThemeBackend.borderRadius; buttonIcon: "󰅖"; iconFontSize: toolbar.s(18); accentColor: ThemeBackend.red; textColor: ThemeBackend.crust; onClicked: { if (toolbar.hostWin) toolbar.hostWin.deactivate(); }
            }
        }
    }

    Item {
        id: captureSection
        anchors.bottom: parent.bottom
        anchors.bottomMargin: toolbar.s(12)
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        height: toolbar.s(56)
        z: 10

        Rectangle {
            id: leftLineBase
            height: toolbar.s(4)
            radius: toolbar.s(2)
            color: Qt.rgba(ThemeBackend.text.r, ThemeBackend.text.g, ThemeBackend.text.b, 0.1)
            anchors.left: parent.left
            anchors.leftMargin: toolbar.s(24)
            anchors.right: actionBtnContainer.left
            anchors.rightMargin: toolbar.s(16)
            anchors.verticalCenter: parent.verticalCenter
            clip: true

            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: actionArea.containsMouse ? parent.width : 0
                radius: toolbar.s(2)
                Behavior on width { enabled: toolbar.hostWin ? (toolbar.hostWin.animateChanges && !toolbar.hostWin.isRefreezing) : false; NumberAnimation { duration: 500; easing.type: Easing.InOutExpo } }

                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: (toolbar.hostWin && toolbar.hostWin.isVideoMode) ? ThemeBackend.red : ThemeBackend.mauve }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }
        }

        Item {
            id: actionBtnContainer
            width: toolbar.s(56)
            height: width
            anchors.centerIn: parent
            z: 20

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.color: (toolbar.hostWin && toolbar.hostWin.isVideoMode) ? Qt.alpha(ThemeBackend.red, 0.4) : Qt.alpha(ThemeBackend.surface1, 0.8)
                border.width: toolbar.s(2)
                Behavior on border.color { enabled: toolbar.hostWin ? (toolbar.hostWin.animateChanges && !toolbar.hostWin.isRefreezing) : false; ColorAnimation { duration: 250 } }
            }

            Rectangle {
                width: actionArea.pressed ? toolbar.s(32) : (actionArea.containsMouse ? toolbar.s(40) : toolbar.s(36))
                height: width
                radius: width / 2
                anchors.centerIn: parent
                color: (toolbar.hostWin && toolbar.hostWin.isVideoMode) ? ThemeBackend.red : ThemeBackend.mauve
                Behavior on color { enabled: toolbar.hostWin ? (toolbar.hostWin.animateChanges && !toolbar.hostWin.isRefreezing) : false; ColorAnimation { duration: 250 } }
                Behavior on width { enabled: toolbar.hostWin ? (toolbar.hostWin.animateChanges && !toolbar.hostWin.isRefreezing) : false; NumberAnimation { duration: 350; easing.type: Easing.OutBack } }
            }

            MouseArea {
                id: actionArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { if (toolbar.hostWin) toolbar.hostWin.executeCapture(false, toolbar.hostWin.isVideoMode); }
            }
        }

        Rectangle {
            id: rightLineBase
            height: toolbar.s(4)
            radius: toolbar.s(2)
            color: Qt.rgba(ThemeBackend.text.r, ThemeBackend.text.g, ThemeBackend.text.b, 0.1)
            anchors.right: parent.right
            anchors.rightMargin: toolbar.s(24)
            anchors.left: actionBtnContainer.right
            anchors.leftMargin: toolbar.s(16)
            anchors.verticalCenter: parent.verticalCenter
            clip: true

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: actionArea.containsMouse ? parent.width : 0
                radius: toolbar.s(2)
                Behavior on width { enabled: toolbar.hostWin ? (toolbar.hostWin.animateChanges && !toolbar.hostWin.isRefreezing) : false; NumberAnimation { duration: 500; easing.type: Easing.InOutExpo } }

                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 1.0; color: (toolbar.hostWin && toolbar.hostWin.isVideoMode) ? ThemeBackend.red : ThemeBackend.mauve }
                }
            }
        }
    }
}
