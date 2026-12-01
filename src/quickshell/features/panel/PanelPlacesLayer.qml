import QtQuick
import "../../"
import "../../ui"

// Sidebar places + mounted/removable drives layer shown while BlankPanel is in File mode.
Item {
    id: placesLayer
    property var panelHost
    property Item chromeItem
    property Item sideClipItem
    property var devListModel
    property var pagesHost

    readonly property Item activeSlot: activePlaceHighlight.slot
    readonly property real activeSlotMidY: activePlaceHighlight.slot
        ? (placeColumn.y + activePlaceHighlight.slot.y + activePlaceHighlight.slot.height * 0.5)
        : 0

    visible: panelHost.fileT > 0
    opacity: panelHost.contentShown
    transform: Translate { y: (placesLayer.panelHost.fileT - 1) * placesLayer.sideClipItem.height }

    Rectangle {
        id: activePlaceHighlight
        readonly property int cell: {
            for (let i = 0; i < placesLayer.panelHost.filePlaces.length; i++)
                if (placesLayer.panelHost.filePlaces[i].path === placesLayer.panelHost.filePath) return i;
            return -1;
        }
        readonly property int devCell: cell < 0 ? placesLayer.panelHost.devIndexOfMount(placesLayer.panelHost.filePath) : -1
        readonly property Item slot: cell >= 0 && placeRepeater.count > cell ? placeRepeater.itemAt(cell)
                                   : devCell >= 0 && devRepeater.count > devCell ? devRepeater.itemAt(devCell) : null
        opacity: slot ? 1 : 0
        x: placeColumn.x + placesLayer.panelHost.s(9)
        y: placeColumn.y + (slot ? slot.y : 0) - placesLayer.panelHost.s(4)
        width: placeColumn.width - placesLayer.panelHost.s(17)
        height: placesLayer.panelHost.s(44) + placesLayer.panelHost.s(8)
        radius: Math.min(ThemeBackend.clampedBorderRadius, placesLayer.panelHost.s(14))
        color: Qt.rgba(placesLayer.panelHost.cAccent.r, placesLayer.panelHost.cAccent.g, placesLayer.panelHost.cAccent.b, 0.22)
        border.width: 1.4
        border.color: placesLayer.panelHost.cAccent
        Behavior on y { enabled: placesLayer.panelHost.fileT === 1; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }

    GlassLens {
        readonly property Item slot: placeColumn.hoverSlot
        shown: placesLayer.panelHost.contentShown > 0.5 && placesLayer.panelHost.fileT === 1
        targetX: placeColumn.x + placesLayer.panelHost.s(6)
        targetY: slot ? placeColumn.y + slot.y - placesLayer.panelHost.s(6) : 0
        targetWidth: slot ? placeColumn.width - placesLayer.panelHost.s(12) : 0
        targetHeight: slot ? slot.height + placesLayer.panelHost.s(12) : 0
        radius: ThemeBackend.clampedBorderRadius
        tintColor: ThemeBackend.surface1
        tintAmount: 0.25
        shadow: 0
        restPress: 0.2
        magnify: placesLayer.panelHost.s(4)
        press: slot && slot.pressed ? 0.8 : 0
    }

    Column {
        id: placeColumn
        property Item hoverSlot: null
        x: placesLayer.chromeItem.x + placesLayer.chromeItem.width - placesLayer.chromeItem.sideW
        y: placesLayer.chromeItem.y + placesLayer.chromeItem.topH + placesLayer.panelHost.s(24)
        width: placesLayer.chromeItem.sideW
        spacing: placesLayer.panelHost.s(8)

        Repeater {
            id: placeRepeater
            model: placesLayer.panelHost.filePlaces
            Item {
                id: placeSlot
                required property var modelData
                readonly property bool current: placesLayer.panelHost.filePath === modelData.path
                readonly property bool pressed: placeMa.pressed
                readonly property bool lensWanted: placeMa.containsMouse && !current
                onLensWantedChanged: {
                    if (lensWanted) placeColumn.hoverSlot = placeSlot;
                    else if (placeColumn.hoverSlot === placeSlot) placeColumn.hoverSlot = null;
                }
                Component.onDestruction: if (placeColumn.hoverSlot === placeSlot) placeColumn.hoverSlot = null
                width: placeColumn.width
                height: placesLayer.panelHost.s(44)
                Text {
                    anchors.centerIn: parent
                    text: placeSlot.modelData.glyph
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: placesLayer.panelHost.s(17)
                    color: placeSlot.current ? ThemeBackend.mauve
                         : placeMa.containsMouse ? ThemeBackend.text : ThemeBackend.subtext0
                    scale: placeMa.pressed ? 0.88 : 1
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutQuart } }
                }
                MouseArea {
                    id: placeMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Sounds.playSfx("reusables/clickbutton/click.wav");
                        placesLayer.panelHost.fileGo(placeSlot.modelData.path);
                    }
                }
            }
        }

        Item {
            width: placeColumn.width
            height: placesLayer.panelHost.s(1)
            visible: placesLayer.devListModel.count > 0
            Rectangle { anchors.centerIn: parent; width: placesLayer.panelHost.s(24); height: placesLayer.panelHost.s(1); color: ThemeBackend.surface1 }
        }

        Repeater {
            id: devRepeater
            model: placesLayer.devListModel
            Item {
                id: devSlot
                required property string dev
                required property string mount
                required property bool removable
                required property bool fresh
                required property bool leaving
                readonly property bool current: mount !== "" && placesLayer.panelHost.filePath === mount
                readonly property bool pressed: devMa.pressed
                readonly property bool lensWanted: devMa.containsMouse && !current && !leaving
                onLensWantedChanged: {
                    if (lensWanted) placeColumn.hoverSlot = devSlot;
                    else if (placeColumn.hoverSlot === devSlot) placeColumn.hoverSlot = null;
                }
                Component.onDestruction: if (placeColumn.hoverSlot === devSlot) placeColumn.hoverSlot = null
                width: placeColumn.width
                height: placesLayer.panelHost.s(44)
                property real drop: fresh ? 1 : 0
                Component.onCompleted: if (fresh) popUp.start()
                onLeavingChanged: if (leaving) { popUp.stop(); dropDown.start(); }
                NumberAnimation { id: popUp; target: devSlot; property: "drop"; to: 0; duration: 460; easing.type: Easing.OutBack }
                SequentialAnimation {
                    id: dropDown
                    NumberAnimation { target: devSlot; property: "drop"; to: 1; duration: 320; easing.type: Easing.InBack }
                    ScriptAction { script: placesLayer.panelHost.devGone(devSlot.dev) }
                }
                transform: Translate { y: devSlot.drop * Math.max(0, placesLayer.chromeItem.y + placesLayer.chromeItem.height - placeColumn.y - devSlot.y) }
                Text {
                    anchors.centerIn: parent
                    text: devSlot.removable ? "󱊞" : "󰋊"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: placesLayer.panelHost.s(17)
                    color: devSlot.current ? ThemeBackend.mauve
                         : devMa.containsMouse ? ThemeBackend.text : ThemeBackend.subtext0
                    scale: devMa.pressed ? 0.88 : 1
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutQuart } }
                }
                MouseArea {
                    id: devMa
                    anchors.fill: parent
                    enabled: !devSlot.leaving
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (m) => {
                        const fl = placesLayer.pagesHost ? placesLayer.pagesHost.fileLoader : null;
                        if (!fl || !fl.item) return;
                        if (m.button === Qt.RightButton) {
                            if (!devSlot.removable) return;
                            const p = devSlot.mapToItem(fl.item, 0, devSlot.height / 2);
                            fl.item.driveMenu(devSlot.dev, devSlot.mount, p.y);
                            return;
                        }
                        Sounds.playSfx("reusables/clickbutton/click.wav");
                        fl.item.openDrive(devSlot.dev, devSlot.mount);
                    }
                }
            }
        }
    }
}
