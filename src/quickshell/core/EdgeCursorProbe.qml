import QtQuick
import Quickshell.Io

// Edge panels ask before auto-hiding: a pointer resting on their screen edge still counts as being on
// them. Hover events can't tell, because the edge strip stops receiving them while a panel is open.
Process {
    id: cursorProbe
    required property var host
    property string edge: ""
    property var answer: null
    command: ["hyprctl", "-j", "cursorpos"]
    stdout: StdioCollector { id: cursorOutput }
    onExited: code => {
        let onEdge = false;
        try {
            const screen = host.screen;
            const x = JSON.parse(cursorOutput.text).x - screen.x;
            const band = Math.max(host.frameInset, 2);
            onEdge = code === 0 && (edge === "left" ? x < band : x >= screen.width - band);
        } catch (failure) {
            onEdge = false;
        }
        const done = answer;
        answer = null;
        if (done) done(onEdge);
    }

    function probe(targetEdge, done) {
        if (running) return;
        edge = targetEdge;
        answer = done;
        running = true;
    }
}
