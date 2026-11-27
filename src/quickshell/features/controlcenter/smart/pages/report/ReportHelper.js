.pragma library

var tagStyles = {
    fixbug:    { name: "Fix bug",   color: "#51cf66" },
    improved:  { name: "Improved",  color: "#4dabf7" },
    stability: { name: "Stability", color: "#b197fc" },
    feature:   { name: "Feature",   color: "#ffd43b" },
    verified:  { name: "Verified",  color: "#51cf66" },
    highlight: { name: "Highlight", color: "#ffa94d" }
};

function tagInfo(t) {
    return tagStyles[t] || tagStyles.improved;
}

function scoreColor(score, maxScore) {
    var m = (maxScore && maxScore > 0) ? maxScore : 10;
    var ratio = (Number(score) || 0) / m;
    if (ratio >= 0.90) return "#51cf66";
    if (ratio >= 0.75) return "#4dabf7";
    if (ratio >= 0.60) return "#ffd43b";
    return "#ff6b6b";
}

function formatScore(score, maxScore) {
    if (score === null || score === undefined || (typeof score === "string" && score.trim() === "")) return "-";
    var s = Number(score);
    if (!isFinite(s)) return "-";
    var m = (maxScore && maxScore > 0) ? Number(maxScore) : 10;
    var sStr = (Math.round(s * 10) % 10 === 0) ? s.toFixed(0) : s.toFixed(1);
    return sStr + "/" + m;
}

function formatScoreShort(score) {
    if (score === null || score === undefined || (typeof score === "string" && score.trim() === "")) return "-";
    var s = Number(score);
    if (!isFinite(s)) return "-";
    return (Math.round(s * 10) % 10 === 0) ? s.toFixed(0) : s.toFixed(1);
}

function parseWeeks(text) {
    try {
        var data = JSON.parse(text);
        if (!data || !data.weeks || data.weeks.length === undefined) return [];
        var out = [];
        for (var i = 0; i < data.weeks.length; i++) {
            var w = data.weeks[i];
            if (w && w.week !== undefined && w.entries && w.entries.length !== undefined) {
                out.push(w);
            }
        }
        out.sort(function(a, b) { return (Number(b.week) || 0) - (Number(a.week) || 0); });
        return out;
    } catch (e) {
        return [];
    }
}
