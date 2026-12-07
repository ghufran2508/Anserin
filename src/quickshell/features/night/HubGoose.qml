import QtQuick
import "../../"
import "."

// The Hub's Goose look: each module is a star of one constellation on the night sky. A star opens its page and the goose
// moves aside for it; the open one closes it again. What it shows and does is BlankPanel's (hub).
Item {
    id: view
    property var hub
    property string edge: "left"
    property bool open: false            // a page is open
    property int hot: -1                 // the star under the pointer
    readonly property bool hovered: hover.hovered
    readonly property Item nightFx: sparks
    readonly property var fileItem: pages.fileItem
    function changed() { open = true; }
    function reveal() { open = true; }
    // opened for a page (anserin msg open blankpanel network), or with a starred one: that page
    function settle() { if (PanelLayout.star !== "" || (typeof masterWindow !== "undefined" && hub.pageOf(masterWindow.activeArg) !== -1)) open = true; }
    Connections { target: view.hub; function onVisibleChanged() { if (!view.hub.visible) { view.open = false; view.hot = -1; view.waveQueue = []; } } }

    // the real star Anser carries the goose's name. at: the module's place on it; lb: where its words go
    readonly property var stars: [
        { id: "user", at: [492, 116], lb: [-26, -66] }, { id: "system", at: [408, 151], lb: [0, 18] }, { id: "music", at: [324, 182], lb: [14, 16] },
        { id: "weather", at: [264, 60], lb: [24, -30] }, { id: "network", at: [114, 3], lb: [-30, -58] }, { id: "launcher", at: [206, 204], lb: [-52, -58] },
        { id: "wallpaper", at: [246, 292], lb: [26, -8] }, { id: "timer", at: [122, 372], lb: [28, -16] }, { id: "calculator", at: [92, 206], lb: [-112, -14] }
    ]
    property real t: open ? 1 : 0        // 0 at home, 1 aside
    Behavior on t { enabled: view.hub.visible; NumberAnimation { duration: 750; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } }
    readonly property real k: 0.84 * t + Math.min(1.62, height / 520) * (1 - t)
    readonly property real fx: 20 * t + 170 * (1 - t)
    readonly property real fy: height / 2 - 160 * t - Math.min(300, height * 0.33) * (1 - t)

    opacity: hub.introContent
    NightVeil { anchors.fill: parent; edge: view.edge; running: view.hub.visible; calm: view.hub.introContent < 1 || (view.t > 0 && view.t < 1) }
    MouseArea { anchors.fill: parent; onClicked: view.hub.closePanel() }
    NightLive { id: live; active: view.hub.visible && view.t < 1 }

    Item {
        id: stage
        x: view.edge === "right" ? parent.width - width : 0
        width: Math.min(1180, parent.width); height: parent.height
        HoverHandler { id: hover }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: (e) => {
                if (e.button !== Qt.LeftButton || view.hub.fileMode || e.x > 900) return;
                const q = [];
                for (let i = 0; i < gooseStars.count; i++) {
                    const it = gooseStars.itemAt(i);
                    if (!it) continue;
                    const p = it.mapToItem(stage, 24, 24);
                    q.push({ idx: i, at: Date.now() + Math.hypot(p.x - e.x, p.y - e.y) * 0.9 });
                }
                view.waveQueue = q;
            }
        }

        Item {
            id: goose
            anchors.fill: parent
            enabled: !view.hub.fileMode
            opacity: view.hub.fileMode ? 0.16 : 1
            Behavior on opacity { NumberAnimation { duration: 300 } }
            NightFigure {
                x: view.fx; y: view.fy; scale: view.k
                width: 560; height: 380
                playing: view.hub.visible
                points: view.stars.map(s => s.at)
                bones: [[0, 1], [1, 2], [2, 5], [5, 8], [2, 3], [3, 4], [2, 6], [6, 7]]
                outline: "M548 120C536 113 524 108 512 106C498 99 482 103 474 114C460 131 438 138 410 140C380 143 350 150 328 162C318 130 298 86 264 56C226 24 176 6 106 0C116 8 126 14 140 21C134 24 128 25 120 25C130 34 140 40 152 45C146 49 140 51 133 52C144 61 155 66 168 69C163 74 158 77 152 79C164 87 175 91 188 93C184 98 180 101 176 103C187 110 198 114 210 116C214 140 214 160 204 178C170 185 130 190 80 194C88 200 94 204 102 208C94 212 86 215 78 219C88 222 98 225 108 226C140 234 176 238 206 236C204 248 198 258 190 266C186 266 180 265 174 264C176 276 174 286 170 296C166 297 160 297 154 296C156 308 154 318 150 327C146 329 140 330 133 330C132 346 126 362 116 380C180 356 246 316 284 238C336 226 372 200 398 172C430 160 466 152 488 140C502 138 522 132 548 120Z"
                detail: "M316 168C286 120 236 70 150 38M306 176C276 136 236 104 176 78M294 184C270 156 244 134 204 118M276 240C244 290 200 330 148 352M264 240C238 280 206 306 166 322M250 240C232 264 212 282 182 290M196 186C160 192 130 198 96 202M200 226C166 226 140 222 110 218M470 120C478 128 488 134 500 134"
            }
            Repeater {
                id: gooseStars
                model: view.stars
                Item {
                    id: star
                    required property var modelData
                    required property int index
                    readonly property int page: view.hub.order.indexOf(modelData.id)
                    readonly property bool here: page !== -1          // a star of the goose whose module is not in the Hub only shines
                    readonly property bool on: here && view.open && !view.hub.fileMode && page === view.hub.page
                    readonly property bool hovered: view.hot === index
                    readonly property string name: PanelLayout.modules[modelData.id] ? PanelLayout.modules[modelData.id].name : ""
                    function pulse() {
                        Night.burst(starWrap, 24, 24, 5, 80, 6);
                        wavePop.restart();
                    }
                    x: view.fx + modelData.at[0] * view.k - 24; y: view.fy + modelData.at[1] * view.k - 24
                    z: hovered ? 2 : 1
                    width: 48; height: 48
                    Item {
                        id: starWrap
                        anchors.fill: parent
                        NightStar {
                            anchors.centerIn: parent
                            size: 17
                            opacity: star.here ? 1 : 0.4
                            scale: star.on ? 2.3 : star.hovered ? 1.6 : star.here ? 1 : 0.6
                            rotation: star.on ? 90 : 0
                            Behavior on scale { NumberAnimation { duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
                            Behavior on rotation { NumberAnimation { duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
                        }
                    }
                    SequentialAnimation {
                        id: wavePop
                        NumberAnimation { target: starWrap; property: "scale"; to: 1.7; duration: 160; easing.type: Easing.OutQuad }
                        NumberAnimation { target: starWrap; property: "scale"; to: 1; duration: 260; easing.type: Easing.OutCubic }
                    }
                    Column {
                        visible: star.here && opacity > 0
                        opacity: view.open ? 0 : 1
                        Behavior on opacity { NumberAnimation { duration: 250 } }
                        x: 24 + star.modelData.lb[0]; y: 24 + star.modelData.lb[1]
                        NightText { text: star.name; color: star.hovered ? Night.text : Night.sub; Behavior on color { ColorAnimation { duration: 250 } } }
                        NightText { width: Math.min(implicitWidth, 190); visible: text !== ""; text: live.of(star.modelData.id); font.pixelSize: 13; color: Night.sub }
                    }
                    NightText {
                        visible: star.here && opacity > 0
                        opacity: view.open && (star.hovered || (star.on && view.hot === -1)) ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 250 } }
                        anchors.horizontalCenter: parent.horizontalCenter; y: 48
                        text: star.name
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: star.here
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: if (containsMouse) view.hot = star.index; else if (view.hot === star.index) view.hot = -1
                        onClicked: {
                            if (star.page !== view.hub.page) { view.hub.setPage(star.page); return; }
                            view.open = !view.open;
                            Sounds.playSfx("reusables/iconbutton/click.wav");
                        }
                    }
                }
            }
        }
        // in File mode the places and drives, in front of the goose
        NightThread {
            x: 110; y: (parent.height - height) / 2
            names: pages.places
            current: pages.place
            opacity: view.hub.fileMode ? 1 : 0
            visible: opacity > 0
            enabled: view.hub.fileMode
            Behavior on opacity { NumberAnimation { duration: 300 } }
            onPicked: (i) => pages.pickPlace(i)
            onRightPicked: (i, rowItem) => pages.menuPlace(i, rowItem)
        }
        Item {
            width: pages.x - 20; height: parent.height
            NightWheel { onStepped: (d) => { if (view.hub.fileMode) view.hub.stepPlace(d); else if (view.open) view.hub.setPage(view.hub.page + d, true); } }
        }
        NightTools { hub: view.hub; x: 84; y: parent.height - 170 }
        NightPages {
            id: pages
            hub: view.hub
            x: 560; width: parent.width - x; height: parent.height
            floating: true
            shown: view.open || opacity > 0
            opacity: view.open ? 1 : 0
            visible: opacity > 0
            enabled: view.open
            Behavior on opacity { NumberAnimation { duration: 220 } }
        }
    }
    property var waveQueue: []
    Timer {
        interval: 24; repeat: true
        running: view.waveQueue.length > 0 && view.hub.visible
        onTriggered: {
            const now = Date.now(), left = [];
            for (let i = 0; i < view.waveQueue.length; i++) {
                const w = view.waveQueue[i];
                if (now >= w.at) { const it = gooseStars.itemAt(w.idx); if (it) it.pulse(); }
                else left.push(w);
            }
            view.waveQueue = left;
        }
    }
    NightFx { id: sparks }
}
