import QtQuick
import "../../"

// Code Lyrics' suggestion box (see CodeLyricsView): while a function or object name is being typed, a small list
// under it offers that name first (selected) and two other names from the song.
Rectangle {
    id: box

    property var view: null
    property var tok: null       // { s, k, done, col } from CodeLyrics.tokenAt
    readonly property real fs: view ? view.fontSize : 14

    readonly property var items: {
        if (!tok || !view) return [];
        const out = [{ s: tok.s, k: tok.k }];
        const ids = view.doc.idents || [];
        const first = tok.s.charAt(0);
        for (const id of ids) if (out.length < 3 && id !== tok.s && id.charAt(0) === first) out.push({ s: id, k: "obj" });
        for (let i = 0; i < ids.length && out.length < 3; i++) {
            const id = ids[(i * 7 + tok.s.length) % ids.length];
            if (!out.some(o => o.s === id)) out.push({ s: id, k: "obj" });
        }
        return out;
    }

    visible: tok !== null && (tok.k === "fn" || tok.k === "obj") && tok.s.length >= 3 && tok.done < tok.s.length
    // sized from the longest name (not from the rows, which take the box's width)
    width: {
        let w = 0;
        for (const it of items) w = Math.max(w, view ? view.metrics.advanceWidth(it.s) * 0.9 : it.s.length * fs * 0.55);
        return Math.max(fs * 10, w + fs * 3.4);
    }
    height: list.implicitHeight + fs * 0.4
    radius: fs * 0.35
    color: ThemeBackend.mantle
    border.width: 1
    border.color: Qt.alpha(ThemeBackend.surface2, 0.8)
    z: 10

    Column {
        id: list
        x: box.fs * 0.2
        y: box.fs * 0.2
        Repeater {
            model: box.items
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: box.width - box.fs * 0.4
                height: Math.round(box.fs * 1.55)
                radius: box.fs * 0.25
                color: index === 0 ? Qt.alpha(ThemeBackend.mauve, 0.22) : "transparent"
                Row {
                    x: box.fs * 0.4
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: box.fs * 0.45
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.k === "fn" ? "󰊕" : "󰀫"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: Math.round(box.fs * 0.9)
                        color: modelData.k === "fn" ? ThemeBackend.mauve : ThemeBackend.blue
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.StyledText
                        // the typed part bold, like an editor's match
                        text: index === 0 && box.tok
                              ? "<b>" + modelData.s.substring(0, box.tok.done) + "</b>" + modelData.s.substring(box.tok.done)
                              : modelData.s
                        font.family: box.view ? box.view.fontFamily : ThemeBackend.fontFamily
                        font.pixelSize: Math.round(box.fs * 0.86)
                        color: ThemeBackend.text
                    }
                }
            }
        }
    }
}
