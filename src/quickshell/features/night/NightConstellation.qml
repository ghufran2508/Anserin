import QtQuick
import Quickshell
import "../../"
import "."

// The night launcher's Applications view: every set of apps is a constellation on springs. Nothing typed shows the
// seven apps used most lately (wheel turns to the rest, seven at a time); typing forms a constellation for 1..7 matches.
Item {
    id: dip
    property var apps                    // LauncherContent's appModel (ListModel)
    property string query: ""
    property bool active: false
    signal picked(int modelIndex)
    signal focusField()

    width: 428; height: 470

    // [places, lines] by count: lone star, pair, Triangle, Cross, Cassiopeia, Auriga, Big Dipper; every page after
    // the first turns the seven apps into another seven-star figure (Swan, Crown, Orion, Scorpius, then round again)
    readonly property var forms: ({
        0: [[], []],
        1: [[[214, 150]], []],
        2: [[[104, 100], [312, 206]], [[0, 1]]],
        3: [[[92, 84], [344, 122], [222, 270]], [[0, 1], [1, 2], [2, 0]]],
        4: [[[222, 38], [86, 150], [372, 178], [232, 292]], [[0, 3], [1, 2]]],
        5: [[[44, 70], [124, 226], [218, 104], [304, 262], [388, 92]], [[0, 1], [1, 2], [2, 3], [3, 4]]],
        6: [[[206, 36], [356, 84], [384, 226], [246, 298], [84, 252], [64, 108]], [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 0]]],
        7: [[[36, 62], [136, 48], [222, 106], [276, 206], [246, 320], [384, 352], [396, 214]], [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 3]]]
    })
    // the seven-app figures of the later pages, one per page
    readonly property var alts: [
        [[[378, 44], [276, 132], [176, 216], [66, 288], [120, 60], [382, 256], [40, 150]], [[0, 1], [1, 2], [2, 3], [1, 4], [1, 5], [4, 6]]],
        [[[54, 148], [110, 92], [174, 58], [238, 50], [302, 66], [358, 108], [178, 206]], [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [2, 6]]],
        [[[92, 84], [300, 84], [158, 190], [214, 190], [270, 190], [112, 306], [300, 306]], [[0, 2], [1, 4], [2, 3], [3, 4], [2, 5], [4, 6]]],
        [[[58, 64], [128, 110], [192, 138], [258, 118], [318, 154], [352, 232], [298, 302]], [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6]]]
    ]
    function altForm(page) { return alts[((page % alts.length) + alts.length) % alts.length]; }

    property var slots: []
    property var shown: []               // slot indices currently on the constellation (0..7)
    property var form: [[], []]
    property int at: 0                   // selected index inside `shown`
    property int sea: 0                  // 7-app page index when query is empty
    property int pageCount: 1
    property string lastSig: ""
    property double born: 0
    property double dustyAt: 0
    property bool moving: false
    property real rx: 60
    property real ry: 40
    property string bigName: ""
    property string bigDesc: ""
    property bool dirty: false

    function iconOf(m) {
        const ic = m.icon || "";
        if (m.fontIcon || ic === "") return "";
        if (/^(file|image|https?):/.test(ic)) return ic;
        if (ic[0] === "/") return "file://" + ic;
        const base = ic.replace(/\.(png|svg|xpm|ico)$/i, ""), p = Quickshell.iconPath(ic, true) || Quickshell.iconPath(base, true);
        return p ? (p[0] === "/" ? "file://" + p : p) : "";
    }

    function initPool() {
        if (slots.length === 14) return;
        const arr = [];
        for (let i = 0; i < 14; i++) {
            arr.push({ key: "", name: "", desc: "", icon: "", fontIcon: "", modelIndex: -1, x: 214, y: 190, vx: 0, vy: 0, o: 0, to: null });
        }
        slots = arr;
    }

    function scheduleRebuild(first) {
        if (dirty) return;
        dirty = true;
        Qt.callLater(() => { dip.dirty = false; dip.rebuild(Boolean(first)); });
    }

    function resetPage() {
        sea = 0;
        lastSig = "";
        scheduleRebuild(true);
    }

    function rebuild(first) {
        initPool();
        const total = apps ? apps.count : 0;
        const q = query.trim();
        pageCount = Math.max(1, Math.ceil(total / 7));
        if (sea >= pageCount) sea = Math.max(0, pageCount - 1);

        const start = sea * 7;
        const end = Math.min(total, start + 7);
        const items = [];
        for (let i = start; i < end; i++) {
            const m = apps.get(i);
            if (!m) continue;
            items.push({
                key: (m.desktop_id || "") + "|" + (m.name || ""),
                name: m.name || "",
                desc: m.description || "",
                icon: iconOf(m),
                fontIcon: m.fontIcon || "",
                modelIndex: i
            });
        }

        const nextForm = (items.length === 7 && sea > 0) ? altForm(sea - 1) : forms[items.length];
        const sig = items.map(x => x.key).join("\n") + "|" + sea;
        if (sig === lastSig && !first) {
            for (let k = 0; k < shown.length && k < items.length; k++) {
                const s = slots[shown[k]];
                s.modelIndex = items[k].modelIndex;
                s.desc = items[k].desc;
            }
            syncBig();
            return;
        }
        lastSig = sig;
        form = nextForm;

        const used = {};
        const nextShown = new Array(items.length);
        for (let k = 0; k < items.length; k++) {
            let found = -1;
            for (let i = 0; i < slots.length; i++) {
                if (!used[i] && slots[i].key === items[k].key && slots[i].o > 0.02) { found = i; break; }
            }
            if (found >= 0) { used[found] = true; nextShown[k] = found; }
        }
        for (let i = 0; i < slots.length; i++) {
            if (!used[i]) slots[i].to = null;
        }
        for (let k = 0; k < items.length; k++) {
            if (nextShown[k] === undefined) {
                let best = -1, bestO = 99;
                for (let i = 0; i < slots.length; i++) {
                    if (used[i]) continue;
                    const score = (slots[i].to ? 10 : 0) + slots[i].o;
                    if (score < bestO) { bestO = score; best = i; }
                }
                if (best < 0) best = k;
                used[best] = true;
                nextShown[k] = best;
            }
            const idx = nextShown[k], p = slots[idx], it = items[k];
            p.key = it.key; p.name = it.name; p.desc = it.desc; p.icon = it.icon; p.fontIcon = it.fontIcon; p.modelIndex = it.modelIndex;
            p.to = form[0][k];
            if (p.o < 0.02 || first) {
                const c = first ? [214, 190] : [rx, ry];
                p.x = c[0]; p.y = c[1]; p.vx = 0; p.vy = 0;
                if (first) p.o = 0.01;
            }
            const node = nodes.itemAt(idx);
            if (node) syncNode(idx, node, items.length === 1 && k === 0, true);
        }
        for (let i = 0; i < slots.length; i++) {
            if (!used[i]) {
                const node = nodes.itemAt(i);
                if (node) { node.activeSlot = false; node.isLone = false; node.isOn = false; }
            }
        }

        shown = nextShown;
        born = Date.now();
        sel(0);
        wake();
    }

    function syncNode(idx, node, lone, activeFlag) {
        if (!node || idx < 0 || idx >= slots.length) return;
        const p = slots[idx];
        node.appName = p.name; node.iconSrc = p.icon; node.glyph = p.fontIcon;
        if (lone !== undefined) node.isLone = lone;
        if (activeFlag !== undefined) node.activeSlot = activeFlag;
    }

    function syncBig() {
        const idx = shown[at];
        if (idx === undefined) {
            bigName = "Nothing";
            bigDesc = query.trim() !== "" ? ("by the name \u201C" + query.trim() + "\u201D") : "";
        } else {
            bigName = slots[idx].name;
            bigDesc = slots[idx].desc;
        }
    }

    function sel(i) {
        if (shown.length === 0) {
            at = 0;
            for (let j = 0; j < 7; j++) { const e = edges.itemAt(j); if (e) e.near = false; }
            syncBig();
            return;
        }
        at = Math.max(0, Math.min(shown.length - 1, i));
        const curSlot = shown[at];
        for (let s = 0; s < slots.length; s++) {
            const node = nodes.itemAt(s);
            if (node) node.isOn = (s === curSlot);
        }
        const pairs = form[1] || [];
        for (let j = 0; j < 7; j++) {
            const e = edges.itemAt(j), pair = pairs[j];
            if (e) e.near = Boolean(pair && (pair[0] === at || pair[1] === at));
        }
        syncBig();
        wake();
    }

    function stepSelection(d) {
        if (shown.length === 0) return;
        sel(at + d);
    }

    function launchCurrent() {
        const idx = shown[at];
        if (idx === undefined) return;
        const p = slots[idx], node = nodes.itemAt(idx);
        if (node) {
            Night.burst(node, node.width / 2, 32, 10, 150, 8);
            Night.ring(node, node.width / 2, 32, 58, 8);
        }
        if (p.modelIndex >= 0) picked(p.modelIndex);
    }

    function wake() {
        if (!visible || !active) return;
        moving = true;
    }

    // Keep constellation lines clear of the icon and the app name under it
    function leave(slotIdx, dx, dy, L) {
        let g = 38;
        if (dy > 0.05) {
            const node = nodes.itemAt(slotIdx);
            const halfW = node ? Math.min(72, node.labelWidth / 2) + 10 : 38;
            const t = Math.min(66 / dy, halfW / Math.max(0.001, Math.abs(dx)));
            if (t * dy > 33) g = Math.max(g, t + 4);
        }
        return Math.min(L * 0.45, g);
    }

    function tick(dt) {
        const now = Date.now();
        let stillGoing = (now - born) < 1200;
        for (let i = 0; i < slots.length; i++) {
            const p = slots[i], on2 = Boolean(p.to);
            const targetO = on2 ? 1 : 0;
            p.o += (targetO - p.o) * Math.min(1, dt * 9);
            if (Math.abs(targetO - p.o) > 0.008) stillGoing = true; else p.o = targetO;
            if (on2) {
                p.vx += ((p.to[0] - p.x) * 120 - p.vx * 15) * dt;
                p.vy += ((p.to[1] - p.y) * 120 - p.vy * 15) * dt;
                p.x += p.vx * dt; p.y += p.vy * dt;
                if (Math.abs(p.vx) + Math.abs(p.vy) > 0.8 || Math.abs(p.to[0] - p.x) + Math.abs(p.to[1] - p.y) > 0.4) stillGoing = true;
                else { p.x = p.to[0]; p.y = p.to[1]; p.vx = p.vy = 0; }
            } else if (p.o > 0.01) {
                p.y += dt * 60;
                stillGoing = true;
            }
            const node = nodes.itemAt(i);
            if (node) {
                node.x = p.x - 44; node.y = p.y - 32;
                node.scale = 0.4 + 0.6 * p.o;
                node.opacity = p.o;
                node.visible = p.o > 0.005;
            }
        }

        const pairs = form[1] || [];
        for (let j = 0; j < 7; j++) {
            const e = edges.itemAt(j);
            if (!e) continue;
            if (j >= pairs.length) { e.visible = false; continue; }
            const pair = pairs[j], aIdx = shown[pair[0]], bIdx = shown[pair[1]];
            if (aIdx === undefined || bIdx === undefined) { e.visible = false; continue; }
            const a = slots[aIdx], b = slots[bIdx];
            const L = Math.hypot(b.x - a.x, b.y - a.y) || 1, dx = (b.x - a.x) / L, dy = (b.y - a.y) / L;
            const g0 = leave(aIdx, dx, dy, L), g1 = leave(bIdx, -dx, -dy, L);
            const k = Math.max(0, Math.min(1, (now - born - 240 - j * 65) / 400)), u = 1 - Math.pow(1 - k, 3);
            if (u <= 0.01) { e.visible = false; continue; }
            const x0 = a.x + dx * g0, y0 = a.y + dy * g0;
            const x1 = b.x - dx * g1, y1 = b.y - dy * g1;
            const full = Math.hypot(x1 - x0, y1 - y0);
            e.x = x0; e.y = y0;
            e.turn = Math.atan2(y1 - y0, x1 - x0) * 57.2958;
            e.span = Math.max(0, full * u);
            e.visible = e.span > 0.5;
        }

        const selIdx = shown[at];
        if (selIdx !== undefined) {
            const p = slots[selIdx], big = shown.length === 1 ? 1.5 : 1;
            const tx = p.x + 30 * big, ty = p.y - 26 * big, kk = Math.min(1, dt * 22);
            rx += (tx - rx) * kk; ry += (ty - ry) * kk;
            const dist = Math.hypot(tx - rx, ty - ry);
            if (dist > 0.35) {
                stillGoing = true;
                if (dist > 8 && now - dustyAt >= 18) {
                    dustyAt = now;
                    Night.fx(dip, rx, ry, (l, x, y) => l.dust(x, y, 12, 0.9));
                }
            }
            runStar.x = rx - runStar.width / 2; runStar.y = ry - runStar.height / 2;
            lamp.x = (rx - 30 * big) - lamp.width / 2; lamp.y = (ry + 26 * big) - lamp.height / 2;
        }
        if (!stillGoing) moving = false;
    }

    FrameAnimation {
        running: dip.moving && dip.visible && dip.active
        onTriggered: dip.tick(Math.max(0.001, Math.min(0.034, frameTime)))
    }

    Connections {
        target: dip.apps
        ignoreUnknownSignals: true
        function onCountChanged() { dip.scheduleRebuild(false); }
        function onDataChanged() { dip.scheduleRebuild(false); }
    }
    onQueryChanged: { sea = 0; scheduleRebuild(false); }
    onActiveChanged: if (active) resetPage(); else moving = false
    onVisibleChanged: if (visible && active) wake()
    Component.onCompleted: { initPool(); scheduleRebuild(true); }

    NightWheel {
        enabled: dip.pageCount > 1
        onStepped: (d) => {
            const next = Math.max(0, Math.min(dip.pageCount - 1, dip.sea + d));
            if (next !== dip.sea) {
                dip.sea = next;
                Sounds.playSfx("reusables/draggable/tick.wav", 0.45);
                dip.scheduleRebuild(false);
            }
        }
    }

    // Constellation lines (glow + crisp)
    Repeater {
        id: edges
        model: 7
        Item {
            id: edge
            property real turn: 0
            property real span: 0
            property bool near: false
            height: 1
            visible: false
            transform: Rotation { angle: edge.turn }
            Rectangle {
                y: -4; width: edge.span; height: 8; radius: 4
                color: Night.accent
                opacity: edge.near ? 0.26 : 0.10
                antialiasing: true
                Behavior on opacity { NumberAnimation { duration: 260 } }
            }
            Rectangle {
                y: -height / 2; width: edge.span; height: edge.near ? 2.4 : 2; radius: 1.2
                color: edge.near ? "#ffffff" : Qt.tint(Night.accent, Qt.rgba(1, 1, 1, 0.65))
                opacity: edge.near ? 1 : 0.82
                antialiasing: true
                Behavior on opacity { NumberAnimation { duration: 260 } }
                Behavior on color { ColorAnimation { duration: 260 } }
            }
        }
    }

    // Soft glow behind the selected star
    NightStar {
        id: lamp
        size: 116; star: 0
        opacity: dip.shown.length > 0 ? 0.42 : 0
        Behavior on opacity { NumberAnimation { duration: 250 } }
    }

    // 14 pooled app stars (7 active + up to 7 departing)
    Repeater {
        id: nodes
        model: 14
        onItemAdded: (idx, item) => {
            if (idx < dip.slots.length && dip.slots[idx].to) {
                const k = dip.shown.indexOf(idx);
                dip.syncNode(idx, item, dip.shown.length === 1 && k === 0, k >= 0);
                item.isOn = (k >= 0 && k === dip.at);
            }
        }
        Item {
            id: node
            required property int index
            property string appName: ""
            property string iconSrc: ""
            property string glyph: ""
            property bool isLone: false
            property bool isOn: false
            property bool activeSlot: false
            readonly property real labelWidth: label.implicitWidth
            width: 88; height: 88
            visible: false
            opacity: 0

            Item {
                x: 17; y: 5; width: 54; height: 54
                scale: node.isLone ? 1.75 : node.isOn ? 1.16 : 1
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
                Image {
                    id: pic
                    anchors.fill: parent
                    source: node.iconSrc
                    sourceSize: Qt.size(108, 108)
                    fillMode: Image.PreserveAspectFit
                    mipmap: true; asynchronous: true
                }
                NightIcon {
                    anchors.fill: parent
                    visible: pic.status !== Image.Ready && pic.status !== Image.Loading
                    text: node.glyph || "󰵆"
                    font.pixelSize: 34
                    color: Night.accent
                }
            }
            NightText {
                id: label
                width: 96
                x: Math.max(-node.x - 6, Math.min(-4, 434 - node.x - width))
                y: node.isLone ? 88 : 66
                horizontalAlignment: Text.AlignHCenter
                text: node.appName
                font.pixelSize: node.isLone ? 16 : 14
                weight: node.isOn ? Font.Medium : Font.Normal
                color: node.isOn ? Night.text : Night.sub
                Behavior on color { ColorAnimation { duration: 200 } }
            }
            MouseArea {
                anchors.fill: parent
                enabled: node.activeSlot
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: {
                    const k = dip.shown.indexOf(node.index);
                    if (k >= 0 && k !== dip.at) dip.sel(k);
                }
                onClicked: {
                    const k = dip.shown.indexOf(node.index);
                    if (k >= 0) { dip.sel(k); dip.launchCurrent(); dip.focusField(); }
                }
            }
        }
    }

    // Runner star gliding to the selected app
    NightStar {
        id: runStar
        size: 25
        opacity: dip.shown.length > 0 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 250 } }
    }

    // Selected app title & subtitle
    Column {
        x: 0; y: 356; width: parent.width; spacing: 2
        NightNum {
            width: parent.width
            size: dip.bigName.length > 9 ? 34 : 46
            text: dip.bigName
            elide: Text.ElideRight
        }
        NightText {
            width: parent.width - (seasRow.visible ? seasRow.width + 12 : 0)
            text: dip.bigDesc
            color: Night.sub
        }
    }

    // Page dots for wheeling or clicking through all apps (7 at a time)
    Row {
        id: seasRow
        anchors.right: parent.right; anchors.rightMargin: 2
        y: 424
        spacing: 4
        visible: dip.pageCount > 1
        readonly property int shownDots: Math.min(dip.pageCount, 7)
        readonly property int offset: dip.pageCount <= 7 ? 0 : Math.max(0, Math.min(dip.pageCount - 7, dip.sea - 3))
        Repeater {
            model: seasRow.shownDots
            Item {
                required property int index
                readonly property int pageIdx: seasRow.offset + index
                readonly property bool current: pageIdx === dip.sea
                width: 14; height: 14
                Rectangle {
                    anchors.centerIn: parent
                    width: 6; height: 6; radius: 3
                    color: current ? Night.accent : dotMa.containsMouse ? Night.text : Night.dim
                    scale: current ? 1.35 : dotMa.containsMouse ? 1.2 : 1
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 220 } }
                }
                MouseArea {
                    id: dotMa
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (dip.sea !== pageIdx) {
                            dip.sea = pageIdx;
                            Sounds.playSfx("reusables/draggable/tick.wav", 0.45);
                            dip.scheduleRebuild(false);
                        }
                    }
                }
            }
        }
    }
}
