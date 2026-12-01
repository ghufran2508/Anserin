import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../"
import "../../ui"

Rectangle {
    id: qrPopupItem
    property var hostWin: null
    property int itemIndex: 0
    property string qText: ""
    property bool qSuccess: false
    property real qTargetX: 0
    property real qTargetY: 0
    property real qBaseScale: 1.0
    property bool fitsTop: false

    function s(v) { return hostWin ? hostWin.s(v) : Scaler.s(v); }

    opacity: (hostWin && hostWin.showQrPopup && !hostWin.isSelecting && !hostWin.isRefreezing) ? 1.0 : 0.0

    x: qTargetX
    y: qTargetY + (fitsTop ? (1.0 - opacity) * s(15) : -(1.0 - opacity) * s(15))

    width: qrPopupLayout.implicitWidth + s(32)
    height: s(52)
    radius: ThemeBackend.borderRadius
    color: ThemeBackend.base
    border.color: qSuccess ? ThemeBackend.green : ThemeBackend.red
    border.width: s(2)

    property bool isHovered: maHover.containsMouse
    scale: isHovered ? 1.0 : qBaseScale
    z: isHovered ? 100 : (40 - itemIndex)
    transformOrigin: Item.Center

    Behavior on opacity { enabled: qrPopupItem.hostWin ? (qrPopupItem.hostWin.animateChanges && !qrPopupItem.hostWin.isRefreezing) : false; NumberAnimation { duration: 400; easing.type: Easing.OutQuart } }
    Behavior on scale { enabled: qrPopupItem.hostWin ? (qrPopupItem.hostWin.animateChanges && !qrPopupItem.hostWin.isRefreezing) : false; NumberAnimation { duration: 250; easing.type: Easing.OutQuart } }

    visible: opacity > 0

    MouseArea { id: maHover; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }

    RowLayout {
        id: qrPopupLayout
        anchors.centerIn: parent
        spacing: qrPopupItem.s(8)

        Text {
            text: qrPopupItem.qText
            color: qrPopupItem.qSuccess ? ThemeBackend.text : ThemeBackend.red
            font.family: ThemeBackend.fontFamily
            font.pixelSize: qrPopupItem.s(13)
            font.weight: Font.DemiBold
            Layout.maximumWidth: qrPopupItem.s(400)
            Layout.leftMargin: qrPopupItem.s(8)
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
        }

        Rectangle { visible: qrPopupItem.qSuccess; width: qrPopupItem.s(2); Layout.fillHeight: true; Layout.topMargin: qrPopupItem.s(10); Layout.bottomMargin: qrPopupItem.s(10); color: ThemeBackend.surface0; radius: qrPopupItem.s(1) }

        IconButton {
            visible: qrPopupItem.qSuccess
            size: qrPopupItem.s(36)
            cornerRadius: ThemeBackend.borderRadius
            buttonIcon: "󰆏"
            iconFontSize: qrPopupItem.s(18)
            accentColor: ThemeBackend.surface0
            textColor: ThemeBackend.text
            onClicked: {
                Quickshell.execDetached(["bash", "-c", `echo -n '${qrPopupItem.qText.replace(/'/g, "'\\''")}' | wl-copy`]);
                if (qrPopupItem.hostWin) qrPopupItem.hostWin.showQrPopup = false;
            }
        }

        IconButton {
            visible: qrPopupItem.qSuccess && (qrPopupItem.qText.startsWith("http://") || qrPopupItem.qText.startsWith("https://"))
            size: qrPopupItem.s(36)
            cornerRadius: ThemeBackend.borderRadius
            buttonIcon: "󰌹"
            iconFontSize: qrPopupItem.s(18)
            accentColor: ThemeBackend.surface0
            textColor: ThemeBackend.text
            onClicked: {
                Quickshell.execDetached(["xdg-open", qrPopupItem.qText]);
                if (qrPopupItem.hostWin) qrPopupItem.hostWin.deactivate();
            }
        }

        Rectangle { width: qrPopupItem.s(2); Layout.fillHeight: true; Layout.topMargin: qrPopupItem.s(10); Layout.bottomMargin: qrPopupItem.s(10); color: ThemeBackend.surface0; radius: qrPopupItem.s(1) }
        IconButton { size: qrPopupItem.s(36); cornerRadius: ThemeBackend.borderRadius; buttonIcon: "󰅖"; iconFontSize: qrPopupItem.s(18); accentColor: ThemeBackend.red; textColor: ThemeBackend.crust; onClicked: { if (qrPopupItem.hostWin) qrPopupItem.hostWin.showQrPopup = false; } }
    }
}
