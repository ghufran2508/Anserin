import QtQuick
import "../../"
import "../panel/pages" as Pages
import "."

// The System page in the night looks: a star as bright as the processor is busy, with every core on its own orbit, and
// what else is in use. Whatever is measured is followed smoothly (`glide`), never jumped to.
Item {
    id: page
    property var hub
    property bool active: false
    property int tab: 0                  // what uses most: 0 the processor, 1 memory
    implicitWidth: 428; implicitHeight: rows.height
    Pages.SystemFeed { id: feed; active: page.active; detailed: true }
    readonly property var cores: feed.pCores.concat(feed.eCores)
    onActiveChanged: if (active) { Sounds.playSfx("quickactions/usage.wav", 0.25); rise.restart(); }
    Component.onCompleted: if (active) rise.restart()
    property real dawn: 0
    NumberAnimation { id: rise; target: page; property: "dawn"; from: 0; to: 1; duration: 1500; easing.type: Easing.OutCubic }

    // ---------- what is shown, on its way to what was measured (in-place arrays: zero per-frame GC churn) ----------
    property real cpu: 0
    property real ghz: 0
    property real temp: 0
    property real ram: 0
    property real gpu: 0
    property var _load: [0, 0, 0, 0, 0, 0, 0, 0]
    property var _head: [0, 2.4, 4.8, 7.2, 9.6, 12, 14.4, 16.8]
    property var users: []              // [{ name, kind, to, at }] mutated in-place, pushed straight to procRep rows
    property bool settled: false         // the first numbers are shown as they come
    // eight orbits: fewer cores leave some empty (-1), more share one
    function coreAt(i) {
        const n = cores.length;
        if (n === 0) return 0.1;
        if (n <= 8) return i < n ? Math.max(0.03, Math.min(1, Number(cores[i]) / 100 || 0)) : -1;
        const part = cores.slice(Math.floor(i * n / 8), Math.floor((i + 1) * n / 8));
        return Math.max(0.03, Math.min(1, part.reduce((a, b) => a + (Number(b) || 0), 0) / part.length / 100));
    }
    // "21%", "1.9 GB", "286 MB" as a number (a share of the processor, or MB), and back
    function size(v) { const s = String(v || "0"), n = parseFloat(s) || 0; return /G/i.test(s) ? n * 1024 : /K/i.test(s) ? n / 1024 : n; }
    function say(n, kind) { return kind === 0 ? (n < 9.95 ? n.toFixed(1) : Math.round(n)) + "%" : n >= 1024 ? (n / 1024).toFixed(1) + " GB" : Math.round(n) + " MB"; }
    readonly property var most: ((tab === 0 ? feed.topCpuProcs : feed.topMemProcs) || []).slice(0, 4)
    onMostChanged: {
        const was = users, kind = tab;
        const next = most.map(p => { const o = was.find(x => x.name === p.name && x.kind === kind), n = size(p.val); return { name: p.name, kind: kind, to: n, at: o ? o.at : n }; });
        users = next;
        for (let i = 0; i < 4; i++) {
            const row = procRep.itemAt(i);
            if (row) { row.procName = next[i] ? next[i].name : ""; row.procKind = next[i] ? next[i].kind : 0; row.procAt = next[i] ? next[i].at : 0; row.hasProc = i < next.length; }
        }
    }
    function glide(dt) {
        const tCpu = SysData.cpu, tRam = SysData.ramPercent, tTemp = SysData.temp;
        if (!settled && feed.cpuGhz > 0) { settled = true; cpu = tCpu; ghz = feed.cpuGhz; temp = tTemp; gpu = feed.gpuPct; ram = tRam; }
        const k = Math.min(1, dt * 2.4), c = Math.min(1, dt * 2.6);
        cpu += (tCpu - cpu) * k; ghz += (feed.cpuGhz - ghz) * k; temp += (tTemp - temp) * k; ram += (tRam - ram) * k; gpu += (feed.gpuPct - gpu) * k;
        const L = _load, H = _head;
        for (let i = 0; i < 8; i++) {
            const to = coreAt(i);
            L[i] = to < 0 ? -1 : L[i] < 0 ? to : L[i] + (to - L[i]) * c;
            H[i] = (H[i] + dt * (0.10 + Math.max(0, L[i]) * 0.75) * (1.5 - i * 0.1)) % 6283.1853;
        }
        star.uCoreA = Qt.vector4d(L[0], L[1], L[2], L[3]);
        star.uCoreB = Qt.vector4d(L[4], L[5], L[6], L[7]);
        star.uHeadA = Qt.vector4d(H[0], H[1], H[2], H[3]);
        star.uHeadB = Qt.vector4d(H[4], H[5], H[6], H[7]);
        for (let i = 0; i < users.length; i++) {
            const u = users[i];
            const d = u.to - u.at;
            if (Math.abs(d) > 0.02) {
                u.at += d * k;
                const row = procRep.itemAt(i);
                if (row) row.procAt = u.at;
            }
        }
    }

    NightPicture {
        x: -30; y: -20; width: 500; height: 420
        quality: 0.72; beat: 16
        running: page.active
        onTicked: (dt) => { star.time += dt; page.glide(dt); }
        ShaderEffect {
            id: star
            property vector2d size: Qt.vector2d(width, height)
            property color accent: Night.accent
            property real time: 0
            property vector2d uC: Qt.vector2d(322, 214)
            property vector4d uCoreA: Qt.vector4d(0, 0, 0, 0)
            property vector4d uCoreB: Qt.vector4d(0, 0, 0, 0)
            property vector4d uHeadA: Qt.vector4d(0, 2.4, 4.8, 7.2)
            property vector4d uHeadB: Qt.vector4d(9.6, 12, 14.4, 16.8)
            property real uR: 66
            property real uLoad: Math.min(1, page.cpu / 100 * 1.15)
            property real uHot: Math.max(0, Math.min(1, (page.temp - 85) / 12))
            property real uIn: page.dawn
            fragmentShader: Night.shaders + "sun.frag.qsb"
        }
    }
    Column {
        id: rows
        width: 428
        NightRise {
            height: 306
            NightNum { id: busy; x: -6; size: 136; height: 134; text: Math.round(page.cpu) }
            NightNum { x: busy.x + busy.implicitWidth + 8; y: 14; size: 57; height: 60; weight: Font.Normal; text: "%" }
            NightText { y: 136; text: "Processor" + (page.ghz > 0 ? ", " + page.ghz.toFixed(2) + " GHz" : "") + (page.temp > 0 ? ", " + Math.round(page.temp) + "°C" : ""); color: Night.sub }
        }
        NightRise {
            turn: 1; height: 88
            Grid {
                columns: 2; columnSpacing: 28
                NightLine { width: 200; height: 44; glides: true; name: "Memory"; value: (page.ram / 100 * feed.ramTotalGb).toFixed(1) + " of " + feed.ramTotalGb.toFixed(1) + " GB"; part: page.ram / 100 }
                NightLine { width: 200; height: 44; glides: true; name: "Graphics"; value: Math.round(page.gpu) + "%"; part: page.gpu / 100; visible: feed.gpuCount > 0 }
                NightLine { width: 200; height: 44; name: "Disk"; value: Math.round(feed.diskUsedGb) + " of " + Math.round(feed.diskTotalGb) + " GB"; part: feed.disk / 100 }
                NightLine { width: 200; height: 44; name: "Battery"; value: feed.batPct + "%" + (feed.full ? ", full" : feed.charging ? ", charging" : ""); part: feed.batPct / 100; visible: Boolean(feed.bat && feed.bat.isLaptopBattery) }
            }
        }
        NightRise {
            turn: 2; height: 54
            NightPageTabs { y: 14; names: ["Processor", "Memory"]; current: page.tab; onPicked: (i) => page.tab = i }
            Row {
                anchors.right: parent.right; y: 14
                visible: feed.hasPowerProfiles
                Repeater {
                    model: [{ icon: "\u{F032A}", id: "Power Saver" }, { icon: "\u{F05D1}", id: "Balanced" }, { icon: "\u{F04C5}", id: "Performance" }]
                    Item {
                        id: mode
                        required property var modelData
                        required property int index
                        readonly property bool on: feed.powerProfile === modelData.id
                        width: 44; height: 40
                        NightIcon { id: modeIcon; anchors.centerIn: parent; text: mode.modelData.icon; font.pixelSize: 20; color: mode.on ? Night.accent : modeArea.containsMouse ? Night.text : Night.dim }
                        NightSwell { id: swell; target: modeIcon }
                        MouseArea { id: modeArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!mode.on) { feed.setPowerProfile(mode.index); swell.play(true); Sounds.playSfx("reusables/toggle/sfx.wav"); } }
                    }
                }
            }
        }
        NightRise {
            turn: 3; height: 136
            Repeater {
                id: procRep
                model: 4
                Item {
                    id: proc
                    required property int index
                    property bool hasProc: index < page.users.length
                    property string procName: index < page.users.length ? page.users[index].name : ""
                    property int procKind: index < page.users.length ? page.users[index].kind : 0
                    property real procAt: index < page.users.length ? page.users[index].at : 0
                    visible: hasProc
                    y: index * 34; width: 428; height: 34
                    NightText { anchors.verticalCenter: parent.verticalCenter; width: 214; text: proc.procName }
                    Rectangle {
                        x: 232; width: 120; height: 2; radius: 1; anchors.verticalCenter: parent.verticalCenter; color: Night.hair
                        Rectangle { width: parent.width * (proc.hasProc ? Math.min(1, proc.procKind === 0 ? proc.procAt / 50 : proc.procAt / 1024 / Math.max(1, feed.ramTotalGb) * 2) : 0); height: 2; radius: 1; color: Night.accent }
                    }
                    NightText { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: proc.hasProc ? page.say(proc.procAt, proc.procKind) : ""; weight: Font.Medium; font.features: ({ "tnum": 1 }) }
                }
            }
        }
    }
}
