import QtQuick
import "../../"
import "CodeLyrics.js" as Code

// One line of Code Lyrics (see CodeLyricsView): its line number and the code typed so far in the syntax colours,
// soft-wrapped like an editor (CodeLyrics.wrap; the pieces after the first are indented), plus what an editor draws
// around it: the inlay hint's chip, the other places the word under the caret is used, a red squiggle once a
// "wrong" name is typed, and the caret itself.
Item {
    id: line

    property var view: null
    property var row: null
    property int number: 1
    property int typed: -1          // typed characters, -1 = not written yet
    property bool caretHere: false
    property bool caretOn: true
    property string word: ""        // the word under the caret, highlighted where else it is used

    readonly property var fm: view ? view.metrics : null
    readonly property real rowH: view ? view.rowH : 20
    readonly property real textX: view && row ? view.gutterW + row.indent * view.indentW : 0
    readonly property real wrapIndent: view ? view.indentW * 2 : 0
    readonly property int cols: row && typed >= 0 ? Code.shownCols(row, typed) : 0

    // the row's pieces, planned on its whole text for this width
    readonly property var pieces: {
        if (!row || !fm) return [{ from: 0, to: 0 }];
        const m = fm, room = width - textX - (view ? view.fontSize : 14);
        return Code.wrap(row, Math.max(room, rowH * 3), Math.max(room - wrapIndent, rowH * 3), (ch) => m.advanceWidth(ch));
    }
    // the pieces shown: those reached by the typing (at least the first)
    readonly property int shownPieces: {
        let n = 1;
        for (let i = 1; i < pieces.length; i++) if (pieces[i].from < cols) n = i + 1;
        return n;
    }
    // the piece a column is in; `start`: the column starts something (a token), else it ends something (the caret),
    // which stays at the end of a piece rather than at the start of the next one
    function pieceOf(col, start) {
        let k = 0;
        for (let i = 1; i < pieces.length; i++) if (start ? pieces[i].from <= col : pieces[i].from < col) k = i;
        return k;
    }
    // where a column sits: { x, y } in this item
    function pointAt(col, start) {
        const k = pieceOf(col, start), p = pieces[k];
        return {
            x: textX + (k > 0 ? wrapIndent : 0) + (fm && row ? fm.advanceWidth(row.text.substring(p.from, Math.min(col, p.to))) : 0),
            y: k * rowH
        };
    }
    readonly property var caretPoint: pointAt(cols)
    // the token under the caret's start (the suggestion box sits under it)
    readonly property var tokPoint: caretHere && view && view.caretTok ? pointAt(view.caretTok.col, true) : null

    height: shownPieces * rowH

    // line number
    Text {
        width: line.view ? line.view.gutterW - line.view.fontSize * 0.9 : 0
        height: line.rowH
        horizontalAlignment: Text.AlignRight
        verticalAlignment: Text.AlignVCenter
        text: line.number
        font.family: line.view ? line.view.fontFamily : ThemeBackend.fontFamily
        font.pixelSize: line.view ? Math.round(line.view.fontSize * 0.86) : 12
        color: line.caretHere ? ThemeBackend.subtext1 : ThemeBackend.overlay0
    }

    // the inlay hint's chip and the word under the caret where it is used on other lines, behind the text
    Repeater {
        model: {
            if (!line.row || line.typed < 0) return [];
            const out = [];
            for (const t of line.row.tokens) {
                if (t.col >= line.cols) break;
                if (t.k === "hint") out.push({ col: t.col, len: t.s.length, hint: true });
                else if (!line.caretHere && line.word !== "" && t.s === line.word && (t.k === "fn" || t.k === "obj" || t.k === "arg"))
                    out.push({ col: t.col, len: t.s.length, hint: false });
            }
            return out;
        }
        delegate: Rectangle {
            required property var modelData
            readonly property var at: line.pointAt(modelData.col, true)
            x: at.x - 2
            y: at.y + line.rowH * 0.11
            width: (line.fm ? line.fm.advanceWidth(line.row.text.substr(modelData.col, modelData.len)) : 0) + 4
            height: line.rowH * 0.78
            radius: 3
            color: modelData.hint ? Qt.alpha(ThemeBackend.surface1, 0.55) : Qt.alpha(ThemeBackend.teal, 0.18)
            border.width: modelData.hint ? 0 : 1
            border.color: Qt.alpha(ThemeBackend.teal, 0.35)
        }
    }

    // the code, one Text per piece
    Repeater {
        model: line.shownPieces
        delegate: Text {
            required property int index
            readonly property var piece: line.pieces[index]
            x: line.textX + (index > 0 ? line.wrapIndent : 0)
            y: index * line.rowH
            height: line.rowH
            verticalAlignment: Text.AlignVCenter
            textFormat: Text.StyledText
            text: line.row && line.view && piece ? Code.renderRange(line.row, line.cols, line.view.syntax, piece.from, piece.to) : ""
            font: line.fm ? line.fm.font : Qt.font({})
        }
    }

    // a red squiggle under the "wrong" name, once it is typed in full
    Canvas {
        readonly property var sq: line.row ? line.row.squiggle : null
        readonly property var at: sq ? line.pointAt(sq.col, true) : ({ x: 0, y: 0 })
        visible: sq !== null && line.typed >= 0 && line.cols >= (sq ? sq.col + sq.len : 0)
        x: at.x
        y: at.y + line.rowH * 0.5 + (line.fm ? line.fm.height / 2 : 6) - 2
        width: sq && line.fm ? Math.max(4, line.fm.advanceWidth(line.row.text.substr(sq.col, sq.len))) : 0
        height: 4
        onWidthChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.strokeStyle = ThemeBackend.red;
            ctx.lineWidth = 1.2;
            ctx.beginPath();
            for (let px = 0; px <= width; px += 2) {
                const py = (px / 2) % 2 === 0 ? 3 : 1;
                if (px === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
            }
            ctx.stroke();
        }
    }

    // the caret: solid while typing, blinking while it waits for the next line
    Rectangle {
        visible: line.caretHere && line.caretOn
        x: line.caretPoint.x
        y: line.caretPoint.y + line.rowH * 0.14
        width: Math.max(2, line.rowH * 0.08)
        height: line.rowH * 0.72
        color: ThemeBackend.text
    }
}
