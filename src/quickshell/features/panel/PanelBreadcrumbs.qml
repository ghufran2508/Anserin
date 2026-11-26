import QtQuick
import Quickshell
import "../../"

// Topbar folder breadcrumbs + double-click full path copy pill for BlankPanel's File page.
Item {
    id: breadWrap
    property var panelHost
    property Item chromeItem
    property var crumbListModel

    visible: panelHost.fileT > 0

    ListView {
        id: crumbs
        anchors.fill: parent
        visible: breadWrap.panelHost.fileT > 0
        enabled: breadWrap.panelHost.fileMode && pathZone.fullT < 0.5
        opacity: breadWrap.panelHost.contentShown * breadWrap.panelHost.fileT * (1 - pathZone.fullT)
        transform: Translate { x: -crumbs.width * 0.3 * pathZone.fullT }
        orientation: ListView.Horizontal
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        spacing: breadWrap.panelHost.s(2)
        model: breadWrap.crumbListModel
        property real _targetLeftMargin: -1
        function syncLeftMargin() {
            if (!breadWrap.chromeItem) return;
            const target = Math.max(0, breadWrap.chromeItem.x + breadWrap.chromeItem.width / 2 - crumbs.contentWidth / 2 - breadWrap.x);
            if (Math.abs(_targetLeftMargin - target) <= 0.5) return;
            _targetLeftMargin = target;
            crumbs.leftMargin = target;
        }
        Behavior on leftMargin { enabled: breadWrap.panelHost.fileT === 1; NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
        Component.onCompleted: Qt.callLater(syncLeftMargin)
        onContentWidthChanged: Qt.callLater(syncLeftMargin)
        onWidthChanged: Qt.callLater(syncLeftMargin)
        onCountChanged: {
            Qt.callLater(syncLeftMargin);
            Qt.callLater(positionViewAtEnd);
        }
        Connections {
            target: breadWrap
            function onXChanged() { Qt.callLater(crumbs.syncLeftMargin); }
        }
        Connections {
            target: breadWrap.chromeItem
            function onXChanged() { Qt.callLater(crumbs.syncLeftMargin); }
            function onWidthChanged() { Qt.callLater(crumbs.syncLeftMargin); }
        }
        add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 0.85; to: 1; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        }
        remove: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: 140; easing.type: Easing.InQuad }
        }
        displaced: Transition { NumberAnimation { property: "x"; duration: 260; easing.type: Easing.OutCubic } }
        delegate: Row {
            id: crumb
            required property string label
            required property string path
            required property int index
            height: crumbs.height
            spacing: breadWrap.panelHost.s(2)
            Text {
                visible: crumb.index > 0
                anchors.verticalCenter: parent.verticalCenter
                text: "›"
                font.family: ThemeBackend.fontFamily
                font.pixelSize: breadWrap.panelHost.s(14)
                color: ThemeBackend.subtext1
            }
            Rectangle {
                readonly property bool last: crumb.index === crumbs.count - 1
                anchors.verticalCenter: parent.verticalCenter
                width: crumbLabel.implicitWidth + breadWrap.panelHost.s(14)
                height: breadWrap.panelHost.s(28)
                radius: height / 2
                color: crumbMa.containsMouse ? ThemeBackend.surface1 : "transparent"
                scale: crumbMa.pressed ? 0.92 : 1
                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutQuart } }
                Text {
                    id: crumbLabel
                    anchors.centerIn: parent
                    text: crumb.label
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: breadWrap.panelHost.s(13)
                    font.bold: parent.last
                    color: parent.last || crumbMa.containsMouse ? ThemeBackend.text : ThemeBackend.subtext0
                }
                MouseArea {
                    id: crumbMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (pathZone.clickWait.running && pathZone.clickPath === crumb.path) {
                            pathZone.clickWait.stop();
                            pathZone.full = true;
                            return;
                        }
                        Sounds.playSfx("reusables/clickbutton/click.wav");
                        pathZone.clickPath = crumb.path;
                        pathZone.clickWait.restart();
                    }
                }
            }
        }
    }

    Item {
        id: pathZone
        anchors.fill: parent
        visible: crumbs.visible
        property bool full: false
        property real fullT: full ? 1 : 0
        Behavior on fullT { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        HoverHandler { id: pathHover; enabled: breadWrap.panelHost.fileMode; onHoveredChanged: if (!hovered) pathZone.full = false }
        property string clickPath: ""
        readonly property Timer clickWait: Timer { interval: 250; onTriggered: breadWrap.panelHost.fileGo(pathZone.clickPath) }
        onFullChanged: if (full) Qt.callLater(() => pathFlick.contentX = Math.max(-pathFlick.leftMargin, pathFlick.contentWidth - pathFlick.width))
        property bool copied: false
        Timer { id: copiedTimer; interval: 1300; onTriggered: pathZone.copied = false }

        Flickable {
            id: pathFlick
            anchors.fill: parent
            visible: pathZone.fullT > 0
            enabled: pathZone.full
            opacity: breadWrap.panelHost.contentShown * breadWrap.panelHost.fileT * pathZone.fullT
            transform: Translate { x: pathFlick.width * 0.3 * (1 - pathZone.fullT) }
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.HorizontalFlick
            contentWidth: pathPill.width
            contentHeight: height
            leftMargin: Math.max(0, breadWrap.chromeItem.x + breadWrap.chromeItem.width / 2 - pathPill.width / 2 - breadWrap.x)
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: (e) => {
                    const d = Math.abs(e.angleDelta.x) > Math.abs(e.angleDelta.y) ? e.angleDelta.x : e.angleDelta.y;
                    pathFlick.contentX = Math.min(Math.max(-pathFlick.leftMargin, pathFlick.contentWidth - pathFlick.width),
                                                  Math.max(-pathFlick.leftMargin, pathFlick.contentX - d));
                }
            }
            Rectangle {
                id: pathPill
                anchors.verticalCenter: parent.verticalCenter
                width: pathText.implicitWidth + breadWrap.panelHost.s(18)
                height: breadWrap.panelHost.s(28)
                radius: height / 2
                color: pathMa.containsMouse ? ThemeBackend.surface1 : "transparent"
                scale: pathMa.pressed ? 0.96 : 1
                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutQuart } }
                Text {
                    id: pathText
                    anchors.centerIn: parent
                    text: pathZone.copied ? "Copied" : breadWrap.panelHost.filePath
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: breadWrap.panelHost.s(13)
                    font.bold: pathZone.copied
                    color: pathZone.copied ? ThemeBackend.mauve : ThemeBackend.text
                }
                MouseArea {
                    id: pathMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Sounds.playSfx("reusables/clickbutton/click.wav");
                        Quickshell.execDetached(["wl-copy", "--", breadWrap.panelHost.filePath]);
                        pathZone.copied = true;
                        copiedTimer.restart();
                    }
                }
            }
        }
    }
}
