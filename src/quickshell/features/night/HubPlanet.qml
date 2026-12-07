import QtQuick
import "../../"
import "."

// The Hub's Planet look: the modules ride round a planet on the screen edge; the wheel or a press turns it, and the one
// at the front is the page. What it shows and does is BlankPanel's (hub).
Item {
    id: view
    property var hub
    property string edge: "left"
    readonly property bool hovered: hover.hovered
    readonly property Item nightFx: sparks
    readonly property var fileItem: pages.fileItem
    function changed() {}
    function reveal() {}
    function settle() { turning.enabled = false; spinTo = at; turning.enabled = true; }

    // in File mode the places and drives ride round it instead
    readonly property var names: hub.fileMode ? pages.places : hub.order.map(id => ({ id: id, name: PanelLayout.modules[id].name, icon: PanelLayout.modules[id].icon }))
    readonly property int at: hub.fileMode ? pages.place : hub.page
    property real spinTo: 0
    property real spin: spinTo
    property double lastSpinMs: 0
    property int spinMs: 320
    onSpinToChanged: {
        const now = Date.now(), dt = now - lastSpinMs;
        lastSpinMs = now;
        spinMs = dt < 140 ? 120 : dt < 280 ? 200 : 320;
    }
    Behavior on spin { id: turning; NumberAnimation { duration: view.spinMs; easing.type: Easing.OutCubic } }
    // how far round one is from the front, the short way
    function away(i) { const n = Math.max(1, names.length), d = ((i % n) + n) % n; return d > n / 2 ? d - n : d; }
    // after both the list and the place in it have changed (File mode swaps them together)
    function follow() { if (view && typeof view.away === "function" && at >= 0) spinTo += away(at - Math.round(spinTo)); }
    onAtChanged: Qt.callLater(follow)
    onNamesChanged: Qt.callLater(follow)
    Component.onCompleted: settle()
    function go(i) {
        const n = names.length;
        if (n === 0) return;
        i = ((i % n) + n) % n;
        if (hub.fileMode) pages.pickPlace(i); else hub.setPage(i);
    }

    property real rise: 0                // it comes in from the edge
    NumberAnimation { id: come; target: view; property: "rise"; from: 0; to: 1; duration: 1000; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out; running: view.hub.visible }

    opacity: hub.introContent
    NightVeil {
        anchors.fill: parent
        edge: view.edge; ends: true
        running: view.hub.visible
        calm: view.hub.introContent < 1 || view.rise < 1 || view.spin !== view.spinTo
        onTicked: (s) => planet.time = s
    }
    MouseArea { anchors.fill: parent; onClicked: view.hub.closePanel() }
    NightLive { id: live; active: view.hub.visible && !view.hub.fileMode }

    Item {
        id: stage
        x: view.edge === "right" ? parent.width - width : 0
        width: Math.min(1180, parent.width); height: parent.height
        HoverHandler { id: hover }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }   // a press on the sky stays in it

        NightOrb {
            id: planet
            x: -340 * (1 - view.rise); y: (parent.height - height) / 2
            width: 300; height: 860
            centre: Qt.point(-130, height / 2)
            radius: 366
            turn: -view.spin * 0.42
        }
        Item {
            width: pages.x - 20; height: parent.height
            NightWheel { onStepped: (d) => { if (view.hub.fileMode) view.hub.stepPlace(d); else view.hub.setPage((view.hub.page + d + view.hub.order.length) % view.hub.order.length, true); } }
        }
        Repeater {
            model: view.names
            Item {
                id: name
                required property var modelData
                required property int index
                readonly property real off: view.away(index - view.spin)
                readonly property bool on: index === view.at
                readonly property string words: view.hub.fileMode ? "" : live.of(modelData.id || "")
                x: -130 + Math.cos(off * 0.29) * 416; y: parent.height / 2 + Math.sin(off * 0.29) * 416 - 24
                width: Math.min(row.implicitWidth, 250); height: 48
                opacity: Math.max(0, 1 - Math.abs(off) * 0.17) * Math.max(0, Math.min(1, view.names.length - 2 * Math.abs(off)))
                visible: opacity > 0.02
                enabled: opacity > 0.15
                Row {
                    id: row
                    height: 48
                    spacing: 14
                    NightIcon { anchors.verticalCenter: parent.verticalCenter; text: name.modelData.icon || ""; color: name.on ? "#ffffff" : area.containsMouse ? Night.text : Night.sub }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        NightText { text: name.modelData.name; font.pixelSize: name.on ? 17 : 15; weight: name.on ? Font.DemiBold : Font.Normal; color: name.on ? "#ffffff" : area.containsMouse ? Night.text : Night.sub }
                        NightText { width: Math.min(implicitWidth, 180); visible: text !== ""; text: name.words; font.pixelSize: 13; color: Night.sub }
                    }
                }
                MouseArea {
                    id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (e) => { if (e.button === Qt.RightButton && view.hub.fileMode) pages.menuPlace(name.index, name); else view.go(name.index); }
                }
            }
        }
        NightTools { hub: view.hub; x: 290; y: parent.height - 92 }
        NightPages { id: pages; hub: view.hub; x: 540; width: parent.width - x; height: parent.height; floating: true }
    }
    NightFx { id: sparks }
}
