import QtQuick
import "../../"
import "."

// The Hub's Horizon look: a tall window of night on the screen edge, its pages hung on a thread (NightPages), the window
// widening for those that need more room. What it shows and does is BlankPanel's (hub).
Item {
    id: view
    property var hub
    property string edge: "left"
    readonly property bool hovered: win.hovered
    readonly property var fileItem: pages.fileItem
    function changed() {}
    function settle() {}
    function reveal() {}

    MouseArea { anchors.fill: parent; onClicked: view.hub.closePanel() }

    NightWindow {
        id: win
        edge: view.edge
        x: edge === "right" ? parent.width - width : 0
        y: 18; height: parent.height - 36
        width: pages.wide ? Math.min(parent.width - 36, 212 + view.hub.s(565) + 28) : 676
        Behavior on width { enabled: view.hub.visible; NumberAnimation { duration: 550; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } }
        seed: 2.3
        open: view.hub.introContent
        running: view.hub.visible

        // in File mode the thread holds the places and drives instead
        NightThread {
            id: nav
            x: 64; y: (parent.height - height) / 2 - 42
            names: view.hub.fileMode ? pages.places : view.hub.order.map(id => ({ id: id, name: PanelLayout.modules[id].name }))
            current: view.hub.fileMode ? pages.place : view.hub.page
            gap: Math.min(53.5, (win.height - 240) / Math.max(1, names.length))
            onPicked: (i) => { if (view.hub.fileMode) view.hub.fileGo(pages.places[i].path); else view.hub.setPage(i); }
            NightWheel { onStepped: (d) => { if (view.hub.fileMode) view.hub.stepPlace(d); else view.hub.setPage(view.hub.page + d, true); } }
        }
        NightTools { hub: view.hub; x: nav.x + 8.5 - 19; y: nav.y + nav.height + 22 }
        NightPages { id: pages; hub: view.hub; x: 212; width: parent.width - x; height: parent.height }
    }
}
