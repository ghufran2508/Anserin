import QtQuick

// One agent's sessions, each shown as a tab of the Studio's terminal (StudioTabBar, StudioTerminals): the first is
// made with the panel, "+" adds more. A session object (ClaudeSession / AgSession) holds everything that belongs to
// that session; the store shows the current one's.
Item {
    id: tabs
    visible: false

    required property var owner              // the agent's store
    required property Component session      // makes a session object
    property var all: []
    property var current: null
    readonly property var open: all.filter(s => !s.closing)
    readonly property bool anyRunning: open.some(s => s.agentRunning)
    readonly property bool anyAttention: open.some(s => s.needsAttention)
    readonly property bool anyStarted: open.some(s => s.started)
    // what the terminals are made from: a list that changes row by row, so the other sessions keep theirs
    readonly property alias model: list
    ListModel { id: list }

    property int nextKey: 1
    function byKey(key) { return all.find(s => s.key === key) || null; }

    function add(cwd) {
        let number = 1;
        while (open.some(s => s.number === number)) number++;
        const s = session.createObject(tabs, { store: owner, key: nextKey++, number: number, cwd: cwd });
        all = all.concat([s]);
        list.append({ key: s.key });
        current = s;
        return s;
    }
    function select(key) {
        const s = byKey(key);
        if (s && !s.closing) current = s;
    }
    // The tab goes at once; its terminal only when the session has really ended (a terminal that is taken away before
    // that makes the whole shell wait for it).
    function close(key) {
        const s = byKey(key), i = open.indexOf(s);
        if (i < 0 || open.length < 2) return;
        if (current === s) current = open[i + 1] || open[i - 1];
        const started = s.started;
        s.closing = true;
        s.stop();
        if (!started) remove(key);
    }
    function remove(key) {
        const s = byKey(key);
        if (!s || !s.closing) return;
        for (let i = 0; i < list.count; i++) if (list.get(i).key === key) { list.remove(i); break; }
        all = all.filter(x => x !== s);
        s.destroy(1000);                     // after its terminal, which still reads it
    }
    function stopAll() { for (const s of all) s.stop(); }
}
