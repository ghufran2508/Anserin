import QtQuick
import "../../ui/expressive"
import "../../"

// Edit module's left card: every module of the left panel, the sidebar's ones first in their order, then the ones
// put away. A shown row is dragged up or down to change the order (the others make room on a spring, the order
// is saved on release); the star at its top right marks the page the panel opens on; the eye shows or puts it
// away. A click on a row with styles picks it, and the cards at the right show its styles.
Rectangle {
    id: rail
    property string selected: ""
    signal select(string moduleId)
    signal warn(string text)

    function s(v) { return Scaler.s(v); }

    // while a row is dragged the list follows this local order; it is saved once, on release
    property var dragOrder: null
    property string dragId: ""
    readonly property var liveOrder: dragOrder || PanelLayout.order
    readonly property var rows: liveOrder.concat(PanelLayout.stored)
    readonly property real rowH: s(60)
    readonly property real rowGap: s(6)

    radius: s(28)
    color: Qt.alpha(ThemeBackend.base, 0.96)
    border.width: 1
    border.color: Qt.alpha(ThemeBackend.surface2, 0.6)
    implicitHeight: listArea.y + rows.length * (rowH + rowGap) - rowGap + s(16)

    Column {
        id: head
        x: rail.s(20); y: rail.s(18)
        spacing: rail.s(2)
        Text { text: "Sidebar"; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(rail.s(16)); font.weight: Font.DemiBold; color: ThemeBackend.text }
        Text {
            text: PanelLayout.order.length + " of " + PanelLayout.slotCount + " shown"
            font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(rail.s(11)); color: ThemeBackend.subtext0
        }
    }

    Item {
        id: listArea
        x: rail.s(12); y: head.y + head.height + rail.s(14)
        width: rail.width - rail.s(24)
        height: rail.rows.length * (rail.rowH + rail.rowGap)

        // the mark beside the picked row, sliding on a spring
        ExSpring { id: markY; token: "spatialDefault"; target: Math.max(0, rail.rows.indexOf(rail.selected)) * (rail.rowH + rail.rowGap) }
        Rectangle {
            visible: rail.rows.indexOf(rail.selected) !== -1
            x: -rail.s(6); y: markY.value + (rail.rowH - height) / 2
            width: rail.s(4); height: rail.s(28); radius: width / 2
            color: ThemeBackend.mauve
        }

        Repeater {
            model: Object.keys(PanelLayout.modules)
            Item {
                id: row
                required property string modelData
                readonly property var info: PanelLayout.modules[modelData]
                readonly property int at: rail.rows.indexOf(modelData)
                readonly property int pos: PanelLayout.order.indexOf(modelData)
                readonly property bool shown: pos !== -1
                readonly property bool picked: rail.selected === modelData
                readonly property bool starred: PanelLayout.star === modelData
                readonly property bool dragging: rail.dragId === modelData
                property real dragY: 0
                readonly property string styleName: {
                    if (!shown) return "Put away";
                    if (!info.styles) return "No styles";
                    const id = PanelLayout.style(modelData);
                    const st = info.styles.find(x => x.id === id);
                    return st ? st.name : "";
                }

                width: listArea.width
                height: rail.rowH
                ExSpring { id: ry; token: "spatialDefault"; target: row.at * (rail.rowH + rail.rowGap) }
                y: dragging ? dragY : ry.value
                z: dragging ? 3 : (picked ? 1 : 0)

                ExSpring { id: press; token: "spatialFast"; eps: 0.0005; target: row.dragging ? 1.03 : (rowMa.pressed ? 0.97 : 1) }
                scale: press.value

                Rectangle {
                    anchors.fill: parent
                    radius: rail.s(18)
                    color: row.dragging ? ThemeBackend.surface1 : (row.picked ? Qt.alpha(ThemeBackend.mauve, 0.16) : Qt.alpha(ThemeBackend.surface0, 0.7))
                    border.width: row.picked ? 1 : 0
                    border.color: Qt.alpha(ThemeBackend.mauve, 0.5)
                    Behavior on color { ColorAnimation { duration: ExMotion.fast } }
                }
                ExStateLayer {
                    anchors.fill: parent
                    radius: rail.s(18)
                    color: ThemeBackend.text
                    hovered: rowMa.containsMouse
                    pressed: rowMa.pressed
                }
                MouseArea {
                    id: rowMa
                    anchors.fill: parent
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: row.dragging ? Qt.ClosedHandCursor : (row.shown ? Qt.OpenHandCursor : (row.info.styles ? Qt.PointingHandCursor : Qt.ArrowCursor))
                    property real startY: 0
                    property real startRowY: 0
                    property bool wasDrag: false       // the release that ends a drag is not a click
                    onPressed: (m) => { startY = mapToItem(listArea, m.x, m.y).y; startRowY = row.y; wasDrag = false; }
                    onPositionChanged: (m) => {
                        if (!pressed || !row.shown) return;
                        const dy = mapToItem(listArea, m.x, m.y).y - startY;
                        if (!row.dragging) {
                            if (Math.abs(dy) < rail.s(6)) return;
                            rail.dragOrder = PanelLayout.order.slice();
                            rail.dragId = row.modelData;
                        }
                        const step = rail.rowH + rail.rowGap;
                        const last = rail.dragOrder.length - 1;
                        row.dragY = Math.max(-rail.s(6), Math.min(last * step + rail.s(6), startRowY + dy));
                        const want = Math.max(0, Math.min(last, Math.round(row.dragY / step)));
                        const now = rail.dragOrder.indexOf(row.modelData);
                        if (want !== now) {
                            const next = rail.dragOrder.slice();
                            next.splice(now, 1);
                            next.splice(want, 0, row.modelData);
                            rail.dragOrder = next;
                            Sounds.playSfx("reusables/draggable/tick.wav", 0.5);
                        }
                    }
                    onReleased: row.endDrag()
                    onCanceled: row.endDrag()
                    onClicked: {
                        if (row.dragging || wasDrag || !row.info.styles) return;
                        Sounds.playSfx("reusables/clickbutton/click.wav");
                        rail.select(row.modelData);
                    }
                }
                // saves the dragged order once, then lets the row settle from where it was let go
                function endDrag() {
                    if (!row.dragging) return;
                    rowMa.wasDrag = true;
                    ry.startFrom(row.dragY);
                    PanelLayout.reorder(rail.dragOrder);
                    rail.dragId = "";
                    rail.dragOrder = null;
                }

                ExShape {
                    id: badge
                    x: rail.s(10)
                    anchors.verticalCenter: parent.verticalCenter
                    width: rail.s(38); height: width
                    shape: row.picked ? "cookie" : "circle"
                    lobes: 9
                    spin: row.picked ? 25 : 0
                    color: row.picked ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.mauve, 0.2)
                    opacity: row.shown ? 1 : 0.5
                    Behavior on color { ColorAnimation { duration: ExMotion.fast } }
                    Text {
                        anchors.centerIn: parent
                        text: row.info.icon
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: Math.round(rail.s(17))
                        color: row.picked ? ThemeBackend.crust : ThemeBackend.mauve
                    }
                }

                Column {
                    anchors.left: badge.right; anchors.leftMargin: rail.s(12)
                    anchors.right: tools.left; anchors.rightMargin: rail.s(6)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: rail.s(1)
                    opacity: row.shown ? 1 : 0.5
                    Text { text: row.info.name; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(rail.s(13)); font.weight: Font.DemiBold; color: ThemeBackend.text }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: row.styleName
                        font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(rail.s(11))
                        color: row.picked ? ThemeBackend.mauve : ThemeBackend.subtext0
                    }
                }

                Row {
                    id: tools
                    anchors.right: parent.right; anchors.rightMargin: rail.s(30)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: rail.s(2)
                    ExButton {
                        variant: "text"; size: "xs"; icon: row.shown ? "󰈈" : "󰈉"
                        clickSound: "reusables/switch/sfx.wav"
                        onClicked: {
                            if (row.shown) {
                                if (!PanelLayout.remove(row.modelData)) rail.warn("The sidebar keeps at least one module");
                            } else if (!PanelLayout.show(row.modelData)) {
                                rail.warn("The sidebar holds " + PanelLayout.slotCount + " modules");
                            }
                        }
                    }
                }

                // the star, top right: filled on the page the panel opens on; on other shown rows it shows on hover
                Item {
                    id: starBtn
                    visible: row.shown
                    anchors.top: parent.top; anchors.right: parent.right
                    anchors.topMargin: rail.s(4); anchors.rightMargin: rail.s(4)
                    width: rail.s(26); height: width
                    opacity: row.starred ? 1 : (starMa.containsMouse ? 0.9 : (rowMa.containsMouse ? 0.45 : 0))
                    Behavior on opacity { NumberAnimation { duration: ExMotion.fast } }
                    ExSpring { id: starPop; token: "spatialFast"; eps: 0.0005; target: starMa.pressed ? 0.8 : (row.starred ? 1 : 0.92) }
                    scale: starPop.value
                    Text {
                        anchors.centerIn: parent
                        text: row.starred ? "󰓎" : "󰓒"
                        font.family: ThemeBackend.iconFont; font.pixelSize: Math.round(rail.s(14))
                        color: row.starred ? ThemeBackend.mauve : ThemeBackend.subtext0
                    }
                    MouseArea {
                        id: starMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { Sounds.playSfx("reusables/clickbutton/click.wav"); PanelLayout.toggleStar(row.modelData); }
                    }
                }
            }
        }
    }
}
