.pragma library
// Code Lyrics: turns a song's timed lyrics into a TypeScript file, one statement per sung line, the same code for the
// same line every time (patterns picked by a hash of the text). Used by CodeLyricsView.qml.
//
// build(lyrics, title, note) -> {
//   fileName, fnName, introRow (the row the caret waits on before the first line), idents (names for suggestions),
//   rows: [{ lyric, indent, tokens: [{ s, k, col }], text, typeLen, squiggle: { col, len } | null }],
//   lyricRows: [[rowIndex, ...] per lyric]    the rows typed while that lyric is sung (its line, then any "}")
// }
// Token kinds: kw (keyword), fn (function / method), obj (object), arg, str, num, punc, com (comment), hint (inlay
// hint, shown but never typed). `col` is the token's start in the row's shown text (hints included), `typeLen` the
// number of typed characters (hints left out).

const KEYWORDS = ["async", "function", "const", "let", "if", "else", "while", "for", "of", "return", "await", "new",
                  "this", "in", "do", "true", "false", "null", "break", "try", "catch", "throw", "import", "from"];
const HINTS = ["text", "mood", "line", "value", "heart", "time", "key", "data"];

function hash(str) {
    let h = 2166136261;
    for (let i = 0; i < str.length; i++) {
        h ^= str.charCodeAt(i);
        h = Math.imul(h, 16777619);
    }
    return h >>> 0;
}

function words(text) {
    return String(text || "").toLowerCase().replace(/[’']/g, "").split(/[^a-z0-9]+/).filter(w => w.length > 0)
        .map(w => /^[0-9]/.test(w) && !/^[0-9]+$/.test(w) ? "_" + w : w);
}

// a line counts as code-able when it is mostly Latin letters; anything else (Thai, Japanese, …) is kept as a string
function isLatin(text) {
    const t = String(text || "").replace(/\s+/g, "");
    if (t === "") return false;
    const latin = (t.match(/[A-Za-z0-9'’,.!?()"\-]/g) || []).length;
    return latin / t.length > 0.85;
}

function camel(text, fallback) {
    const w = words(text).filter(x => !/^[0-9_]/.test(x));
    if (w.length === 0) return fallback;
    return w.slice(0, 4).map((x, i) => i === 0 ? x : x.charAt(0).toUpperCase() + x.slice(1)).join("");
}

function kindOf(w, fallback) {
    if (/^[0-9]+$/.test(w)) return "num";
    return KEYWORDS.indexOf(w) >= 0 ? "kw" : fallback;
}

// w0.w1(w2, w3).w4(w5, w6)… ; the first argument may get an inlay hint
function chain(ws, h, out, withHint) {
    out.push({ s: ws[0], k: kindOf(ws[0], "obj") });
    if (ws.length === 1) { out.push({ s: "()", k: "punc" }); return; }
    let i = 1, first = true;
    while (i < ws.length) {
        out.push({ s: ".", k: "punc" });
        out.push({ s: ws[i], k: kindOf(ws[i], "fn") });
        i++;
        out.push({ s: "(", k: "punc" });
        const args = ws.slice(i, i + 2);
        for (let a = 0; a < args.length; a++) {
            if (a > 0) out.push({ s: ", ", k: "punc" });
            if (first && a === 0 && withHint) out.push({ s: HINTS[h % HINTS.length] + ":", k: "hint" });
            out.push({ s: args[a], k: kindOf(args[a], "arg") });
        }
        first = false;
        i += args.length;
        out.push({ s: ")", k: "punc" });
    }
}

function finish(tokens, indent, lyric, squiggleKind) {
    let col = 0, text = "", typeLen = 0, squiggle = null;
    for (const t of tokens) {
        t.col = col;
        col += t.s.length;
        text += t.s;
        if (t.k !== "hint") typeLen += t.s.length;
        if (!squiggle && squiggleKind && t.k === squiggleKind) squiggle = { col: t.col, len: t.s.length };
    }
    return { lyric: lyric, indent: indent, tokens: tokens, text: text, typeLen: typeLen, squiggle: squiggle };
}

function build(lyrics, title, note) {
    const list = lyrics || [];
    const fnName = camel(title, "song");
    const rows = [];
    const lyricRows = [];
    rows.push(finish([{ s: "async", k: "kw" }, { s: " ", k: "punc" }, { s: "function", k: "kw" }, { s: " ", k: "punc" },
                      { s: fnName, k: "fn" }, { s: "() {", k: "punc" }], 0, -1, null));
    // no lyrics yet: a comment says why ("Searching lyrics...", "No lyrics found", ...)
    if (list.length === 0 && note) rows.push(finish([{ s: "// " + note, k: "com" }], 1, -1, null));
    const introRow = rows.length - 1;

    let depth = 0, left = 0;   // open blocks and lines left before the innermost one closes
    for (let i = 0; i < list.length; i++) {
        const raw = String(list[i].text || "").trim();
        const h = hash(raw + "#" + (i % 7));
        const indent = 1 + depth;
        const mine = [];
        let t = [];
        let opens = false;

        if (raw === "" || raw === "♪" || /^[♪♫\s]+$/.test(raw)) {
            const gap = i + 1 < list.length ? Math.max(0, list[i + 1].time - list[i].time) : 4;
            t = [{ s: "await", k: "kw" }, { s: " ", k: "punc" }, { s: "sleep", k: "fn" }, { s: "(", k: "punc" },
                 { s: String(Math.round(gap * 1000)), k: "num" }, { s: ");", k: "punc" }, { s: " // ♪", k: "com" }];
        } else if (!isLatin(raw)) {
            t = [{ s: "console", k: "obj" }, { s: ".", k: "punc" }, { s: "log", k: "fn" }, { s: "(", k: "punc" },
                 { s: "\"" + raw.replace(/"/g, "\\\"") + "\"", k: "str" }, { s: ");", k: "punc" }];
        } else {
            const ws = words(raw);
            const p = h % 10;
            const hint = (h >> 4) % 3 === 0;
            if ((ws[0] === "if" || ws[0] === "while") && ws.length >= 2 && depth < 2 && i + 2 < list.length) {
                // the line itself starts a block: "If it's feminine intuition" -> if (its.feminine(intuition)) {
                t.push({ s: ws[0], k: "kw" }, { s: " (", k: "punc" });
                chain(ws.slice(1), h, t, hint);
                t.push({ s: ") {", k: "punc" });
                opens = true;
            } else if (p <= 1 && depth < 2 && ws.length >= 2 && i + 2 < list.length) {
                t.push({ s: p === 0 ? "if" : "while", k: "kw" }, { s: " (", k: "punc" });
                chain(ws, h, t, hint);
                t.push({ s: ") {", k: "punc" });
                opens = true;
            } else if (p <= 3 && ws.length >= 3) {
                t.push({ s: p === 2 ? "const" : "let", k: "kw" }, { s: " ", k: "punc" }, { s: ws[0], k: kindOf(ws[0], "obj") },
                       { s: " = ", k: "punc" });
                chain(ws.slice(1), h, t, hint);
                t.push({ s: ";", k: "punc" });
            } else if (p === 4 && ws.length >= 2) {
                t.push({ s: "await", k: "kw" }, { s: " ", k: "punc" });
                chain(ws, h, t, hint);
                t.push({ s: ";", k: "punc" });
            } else if (p === 5 && ws.length >= 2 && depth > 0) {
                t.push({ s: "return", k: "kw" }, { s: " ", k: "punc" });
                chain(ws, h, t, hint);
                t.push({ s: ";", k: "punc" });
            } else {
                chain(ws, h, t, hint);
                t.push({ s: ";", k: "punc" });
            }
        }

        mine.push(rows.length);
        rows.push(finish(t, indent, i, (h >> 7) % 4 === 0 ? "fn" : null));
        if (opens) {
            depth++;
            left = 2 + (h >> 9) % 2;
        } else if (depth > 0 && --left <= 0) {
            depth--;
            mine.push(rows.length);
            rows.push(finish([{ s: "}", k: "punc" }], 1 + depth, i, null));
            left = depth > 0 ? 1 : 0;
        }
        lyricRows.push(mine);
    }
    // close what is still open after the last line, then the function itself
    const tail = list.length - 1;
    while (depth > 0) {
        depth--;
        if (tail >= 0) lyricRows[tail].push(rows.length);
        rows.push(finish([{ s: "}", k: "punc" }], 1 + depth, tail, null));
    }
    if (tail >= 0) lyricRows[tail].push(rows.length);
    rows.push(finish([{ s: "}", k: "punc" }], 0, tail, null));
    const idents = [];
    for (const r of rows)
        for (const t of r.tokens)
            if ((t.k === "fn" || t.k === "obj") && t.s.length >= 3 && idents.indexOf(t.s) < 0) idents.push(t.s);
    return { fileName: fnName + ".ts", fnName: fnName, rows: rows, lyricRows: lyricRows, introRow: introRow, idents: idents };
}

function esc(s) {
    return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/ {2,}/g, (m) => "&nbsp;".repeat(m.length));
}

// how many shown characters (hints included) `typed` typed characters cover
function shownCols(row, typed) {
    let left = typed, cols = 0;
    for (const t of row.tokens) {
        if (left <= 0) break;
        if (t.k === "hint") { cols += t.s.length; continue; }
        const n = Math.min(t.s.length, left);
        cols += n;
        left -= n;
    }
    return cols;
}

// the token being typed (for the suggestion box): { s, k, done, col } or null
function tokenAt(row, typed) {
    let left = typed;
    for (const t of row.tokens) {
        if (t.k === "hint") continue;
        if (left <= t.s.length) return left > 0 ? { s: t.s, k: t.k, done: left, col: t.col } : null;
        left -= t.s.length;
    }
    return null;
}

// the last name typed in full on the row (its other uses get highlighted), or ""
function lastWord(row, typed) {
    let left = typed, word = "";
    for (const t of row.tokens) {
        if (t.k === "hint") continue;
        if (left < t.s.length) break;
        left -= t.s.length;
        if (t.k === "fn" || t.k === "obj" || t.k === "arg") word = t.s;
    }
    return word;
}

// Soft wrap like an editor's: the row's shown text cut into pieces [{from, to}] (columns) that fit `firstW` (the first
// piece) and `restW` (the others, indented). It is planned on the whole row, so a word never jumps to the next line
// while it is being typed. Breaks after a space or between tokens; a piece with no such place breaks anywhere.
// `measure(ch)` gives one character's width.
function wrap(row, firstW, restW, measure) {
    const text = row.text;
    const breakAt = {};
    for (const t of row.tokens) breakAt[t.col] = true;
    const out = [];
    let from = 0, w = 0, lastBreak = -1;
    for (let p = 0; p < text.length; p++) {
        // never before closing punctuation (a lone ";" or ")" on the next line)
        if (p > from && (breakAt[p] || text.charAt(p - 1) === " ") && ";),.:]}".indexOf(text.charAt(p)) < 0) lastBreak = p;
        const cw = measure(text.charAt(p));
        if (w + cw > (out.length === 0 ? firstW : restW) && p > from) {
            const cut = lastBreak > from ? lastBreak : p;
            out.push({ from: from, to: cut });
            from = cut;
            lastBreak = -1;
            w = 0;
            for (let q = from; q < p; q++) w += measure(text.charAt(q));
        }
        w += cw;
    }
    out.push({ from: from, to: text.length });
    return out;
}

// the StyledText of the shown columns [from, to) of a row whose first `cols` shown columns are written
function renderRange(row, cols, colors, from, to) {
    const end = Math.min(to, cols);
    let out = "";
    for (const t of row.tokens) {
        const a = Math.max(t.col, from), b = Math.min(t.col + t.s.length, end);
        if (b <= a) continue;
        out += "<font color='" + (t.k === "hint" ? colors.hint : (colors[t.k] || colors.arg)) + "'>" + esc(t.s.substring(a - t.col, b - t.col)) + "</font>";
    }
    return out;
}
