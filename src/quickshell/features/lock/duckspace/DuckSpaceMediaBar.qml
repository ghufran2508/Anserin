import QtQuick
import "../../../"

// Compact download/verify/extract progress & missing-media bar displayed cleanly under the
// Lock screen Style carousel whenever Duck space is selected.
Item {
    id: root
    property var media: null
    property real cornerRadius: 12

    signal downloadRequested()
    signal cancelRequested()

    readonly property bool isBusy: media ? media.busy : false
    readonly property bool isReady: media ? media.ready : false
    readonly property bool isChecked: media ? media.checked : false
    readonly property string phase: media ? media.phase : "idle"
    readonly property real progress: media ? media.progress : 0

    readonly property bool showMissing: isChecked && !isReady && !isBusy
    visible: isBusy || showMissing
    implicitHeight: isBusy ? dlCard.implicitHeight : (showMissing ? missingBar.height : 0)
    height: implicitHeight

    // Active download / verify / extract progress panel
    Rectangle {
        id: dlCard
        visible: root.isBusy
        width: parent.width
        implicitHeight: dlCol.implicitHeight + 24
        height: implicitHeight
        radius: root.cornerRadius
        color: Qt.rgba(0.05, 0.08, 0.14, 0.90)
        border.width: 1
        border.color: Qt.rgba(0.60, 0.84, 1.0, 0.35)

        Column {
            id: dlCol
            anchors.left: parent.left; anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 12
            spacing: 8

            Item {
                width: parent.width; height: 18
                Text {
                    anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                    text: root.phase === "verifying" ? "Verifying checksum…"
                        : root.phase === "extracting" ? "Extracting video & audio…"
                        : "Downloading Duck space media…"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 12; font.weight: Font.DemiBold
                    color: "#f0f6ff"
                }
                Text {
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    text: root.phase === "downloading" ? (Math.round(root.progress * 100) + "%") : "…"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 12; font.weight: Font.Bold
                    color: "#8ce0ff"
                }
            }

            Rectangle {
                width: parent.width; height: 7; radius: 4; clip: true
                color: Qt.rgba(1, 1, 1, 0.12)
                Rectangle {
                    height: parent.height; radius: 4
                    width: root.phase === "downloading" ? Math.max(parent.height, parent.width * root.progress) : parent.width
                    Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#60b8ff" }
                        GradientStop { position: 1.0; color: "#b6ebff" }
                    }
                }
            }

            Item {
                width: parent.width; height: 22
                Text {
                    anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                    text: root.phase === "downloading" && root.media
                        ? (root.media.doneMb + " / " + root.media.totalMb + " MB · " + root.media.speedMb + " MB/s")
                        : "Stored in ~/.local/state/anserin/lock/duckspace"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 10
                    color: "#9db0cc"
                }
                Rectangle {
                    visible: root.phase === "downloading"
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    width: cLbl.implicitWidth + 16; height: 22; radius: 8
                    color: cMa.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08)
                    Text {
                        id: cLbl; anchors.centerIn: parent; text: "Cancel"
                        font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Medium; color: "#dce8fa"
                    }
                    MouseArea {
                        id: cMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root.cancelRequested()
                    }
                }
            }
        }
    }

    // Missing or error download bar
    Rectangle {
        id: missingBar
        visible: root.showMissing
        width: parent.width; height: 40
        radius: root.cornerRadius
        color: Qt.rgba(0.04, 0.06, 0.11, 0.86)
        border.width: 1
        border.color: root.phase === "error" ? Qt.rgba(1.0, 0.55, 0.55, 0.55) : Qt.rgba(0.65, 0.85, 1.0, 0.32)

        Row {
            anchors.left: parent.left; anchors.right: dlBtn.left
            anchors.leftMargin: 12; anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Text {
                text: root.phase === "error" ? "󰀦" : "󰇚"
                font.family: ThemeBackend.iconFont; font.pixelSize: 15
                color: root.phase === "error" ? "#ffb4b4" : "#9bd4ff"
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                width: parent.width - 24; elide: Text.ElideRight
                text: root.phase === "error"
                    ? (root.media ? root.media.errorText : "Download failed")
                    : ("Video & audio pack not downloaded (" + (root.media ? root.media.packSizeLabel : "~102 MB") + ")")
                font.family: ThemeBackend.fontFamily; font.pixelSize: 11; color: "#e8f0fc"
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Rectangle {
            id: dlBtn
            anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
            width: dlLbl.implicitWidth + 20; height: 28; radius: 10
            color: dlMa.containsMouse ? "#9fd8ff" : "#7cc8ff"
            Behavior on color { ColorAnimation { duration: 140 } }
            Text {
                id: dlLbl; anchors.centerIn: parent
                text: root.phase === "error" ? "Retry" : "Download"
                font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: "#07101c"
            }
            MouseArea {
                id: dlMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: root.downloadRequested()
            }
        }
    }
}
