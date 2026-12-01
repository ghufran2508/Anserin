.pragma library

function getCleanBaseName(name) {
    if (!name) return "";
    let clean = String(name);
    let slash = clean.lastIndexOf("/");
    if (slash !== -1) clean = clean.substring(slash + 1);
    if (clean.startsWith("000_")) clean = clean.substring(4);
    clean = clean.replace(/\.(jpg|jpeg|png|webp|gif|bmp|mp4|mkv|mov|webm)$/i, "");
    return clean;
}

function getCleanName(name) {
    if (!name) return "";
    let clean = String(name);
    let slash = clean.lastIndexOf("/");
    if (slash !== -1) clean = clean.substring(slash + 1);
    return clean.startsWith("000_") ? clean.substring(4) : clean;
}

function getOriginalFileName(safeFileName, srcNameLookup) {
    if (!safeFileName) return "";
    let s = String(safeFileName);
    let slash = s.lastIndexOf("/");
    if (slash !== -1) s = s.substring(slash + 1);
    if (srcNameLookup && srcNameLookup[s]) return srcNameLookup[s];
    let clean = getCleanName(s);
    if (srcNameLookup && srcNameLookup[clean]) return srcNameLookup[clean];
    let base = getCleanBaseName(s);
    if (srcNameLookup && srcNameLookup[base]) return srcNameLookup[base];
    return clean;
}

function isVideoTarget(name, srcNameLookup, thumbLookup) {
    if (!name) return false;
    let s = String(name).toLowerCase();
    let slash = s.lastIndexOf("/");
    if (slash !== -1) s = s.substring(slash + 1);
    if (s.startsWith("000_")) return true;
    if (s.endsWith(".mp4") || s.endsWith(".mkv") || s.endsWith(".mov") || s.endsWith(".webm")) return true;
    let orig = getOriginalFileName(name, srcNameLookup).toLowerCase();
    if (orig.endsWith(".mp4") || orig.endsWith(".mkv") || orig.endsWith(".mov") || orig.endsWith(".webm")) return true;
    let base = getCleanBaseName(name);
    let match = thumbLookup ? (thumbLookup[base] || thumbLookup[s]) : null;
    if (match && match.isVideo) return true;
    return false;
}

function isDownloaded(safeFileName, srcNameLookup) {
    if (!safeFileName || !srcNameLookup) return false;
    let clean = getCleanName(safeFileName);
    let base = getCleanBaseName(safeFileName);
    return !!(srcNameLookup[safeFileName] || srcNameLookup[clean] || srcNameLookup[base]);
}

function itemsEqualToModel(model, newItems) {
    if (model.count !== newItems.length) return false;
    for (let i = 0; i < newItems.length; i++) {
        let cur = model.get(i);
        let nxt = newItems[i];
        if (cur.fileName !== nxt.fileName ||
            cur.fileUrl !== nxt.fileUrl ||
            cur.posterUrl !== nxt.posterUrl ||
            cur.isVideo !== nxt.isVideo ||
            cur.bucket !== nxt.bucket ||
            cur.mtime !== nxt.mtime) {
            return false;
        }
    }
    return true;
}
