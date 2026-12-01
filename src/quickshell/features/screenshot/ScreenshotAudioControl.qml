import QtQuick
import "../../"
import "../../ui"

Item {
    id: audioCtrl
    property var hostWin: null
    property bool fitsOutsideBottom: false
    property bool menuOpen: false

    property string iconOn: ""
    property string iconOff: ""
    property real volumeValue: 1.0
    property bool mutedValue: false
    // a volume of 0 records nothing, so it shows as off (not for the mic, whose level is the system's)
    property bool zeroIsOff: true
    readonly property bool off: mutedValue || (zeroIsOff && volumeValue <= 0)
    // turning a source back on from 0 brings it to full volume
    function toggleOff() {
        if (!off) { muteUpdate(true); return; }
        if (zeroIsOff && volumeValue <= 0) volumeUpdate(1.0);
        muteUpdate(false);
    }
    property bool hasDropdown: false
    property bool sliderOpen: false

    signal volumeUpdate(real newVol)
    signal muteUpdate(bool newMute)
    signal dropdownClicked()
    signal toggleSlider()

    function s(v) { return hostWin ? hostWin.s(v) : Scaler.s(v); }

    implicitHeight: s(36)
    implicitWidth: ctrlRow.width

    Row {
        id: ctrlRow
        anchors.verticalCenter: parent.verticalCenter
        spacing: audioCtrl.s(4)

        IconButton {
            size: audioCtrl.s(36)
            cornerRadius: ThemeBackend.borderRadius
            buttonIcon: audioCtrl.off ? audioCtrl.iconOff : audioCtrl.iconOn
            iconFontSize: audioCtrl.s(18)
            accentColor: audioCtrl.sliderOpen ? ThemeBackend.surface1 : ThemeBackend.surface0
            textColor: audioCtrl.off ? ThemeBackend.red : (audioCtrl.sliderOpen ? ThemeBackend.mauve : ThemeBackend.text)
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: audioCtrl.toggleSlider()
            onRightClicked: audioCtrl.toggleOff()
        }

        Item {
            id: sliderBox
            width: audioCtrl.sliderOpen ? audioCtrl.s(134) : 0
            height: audioCtrl.s(36)
            clip: true
            opacity: audioCtrl.sliderOpen ? 1.0 : 0.0
            visible: width > 0

            Behavior on width {
                enabled: audioCtrl.hostWin ? (audioCtrl.hostWin.animateChanges && !audioCtrl.hostWin.isRefreezing) : false
                NumberAnimation { duration: 600; easing.type: Easing.OutExpo }
            }
            Behavior on opacity {
                enabled: audioCtrl.hostWin ? (audioCtrl.hostWin.animateChanges && !audioCtrl.hostWin.isRefreezing) : false
                NumberAnimation { duration: 500; easing.type: Easing.OutExpo }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onClicked: audioCtrl.toggleOff()
            }

            Draggable {
                id: volSlider
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: audioCtrl.s(4)
                anchors.rightMargin: audioCtrl.s(4)
                height: audioCtrl.s(18)
                from: 0.0
                to: 100.0
                value: Math.round(audioCtrl.volumeValue * 100)
                stepSize: 1.0
                backgroundColor: ThemeBackend.surface1
                accentColor: audioCtrl.mutedValue ? ThemeBackend.surface2 : ThemeBackend.mauve
                gradColor1: audioCtrl.mutedValue ? ThemeBackend.surface2 : ThemeBackend.mauve
                gradColor2: audioCtrl.mutedValue ? ThemeBackend.surface2 : Qt.lighter(ThemeBackend.mauve, 1.05)
                gradColor3: audioCtrl.mutedValue ? ThemeBackend.surface2 : Qt.lighter(ThemeBackend.mauve, 1.10)
                cornerRadius: audioCtrl.s(6)
                handleSize: audioCtrl.s(22)
                handleColor: audioCtrl.mutedValue ? ThemeBackend.overlay0 : Qt.lighter(ThemeBackend.mauve, 1.15)
                handleHoverColor: audioCtrl.mutedValue ? ThemeBackend.subtext0 : Qt.lighter(ThemeBackend.mauve, 1.3)
                handleDragColor: audioCtrl.mutedValue ? ThemeBackend.text : Qt.lighter(ThemeBackend.mauve, 1.45)
                handleBorderColor: Qt.rgba(0, 0, 0, 0.2)

                Connections {
                    target: audioCtrl
                    function onVolumeValueChanged() {
                        volSlider.value = Math.round(audioCtrl.volumeValue * 100);
                    }
                }

                onMoved: val => {
                    audioCtrl.volumeUpdate(val / 100.0);
                }
            }
        }

        IconButton {
            visible: audioCtrl.hasDropdown
            size: audioCtrl.s(36)
            cornerRadius: ThemeBackend.borderRadius
            buttonIcon: audioCtrl.fitsOutsideBottom ? (audioCtrl.menuOpen ? "󰅃" : "󰅀") : (audioCtrl.menuOpen ? "󰅀" : "󰅃")
            iconFontSize: audioCtrl.s(16)
            accentColor: audioCtrl.menuOpen ? ThemeBackend.surface1 : ThemeBackend.surface0
            textColor: audioCtrl.menuOpen ? ThemeBackend.mauve : ThemeBackend.text
            onClicked: audioCtrl.dropdownClicked()
        }
    }
}
