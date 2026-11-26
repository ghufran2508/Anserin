.pragma library

function isSubsequence(sub, str) {
    let i = 0;
    let j = 0;
    while (i < sub.length && j < str.length) {
        if (sub[i] === str[j]) {
            i++;
        }
        j++;
    }
    return i === sub.length;
}

function filterClips(allFetchedClips, query, pinnedLabel, recentLabel) {
    let rawTrimmed = (query || "").trim();
    let q = rawTrimmed.toLowerCase();
    let filtered = [];

    for (let i = 0; i < allFetchedClips.length; i++) {
        let item = allFetchedClips[i];
        let contentLower = (item.content || "").toLowerCase();
        let matchQuality = 0;
        let matches = false;

        if (q.length === 0) {
            matches = true;
        } else {
            if (contentLower === q) {
                matchQuality = 100000;
                matches = true;
            } else if (contentLower.startsWith(q)) {
                matchQuality = 50000;
                matches = true;
            } else if (contentLower.includes(q)) {
                matchQuality = 10000;
                matches = true;
            } else if (isSubsequence(q, contentLower)) {
                matchQuality = 1000;
                matches = true;
            }
        }

        if (matches) {
            filtered.push({
                id: item.id,
                pinned: Boolean(item.pinned),
                content: item.content || "",
                type: item.type || "text",
                sectionCategory: item.pinned ? pinnedLabel : recentLabel,
                score: (item.pinned ? 500000 : 0) + matchQuality
            });
        }
    }

    if (q.length > 0) {
        filtered.sort(function(a, b) {
            if (a.score !== b.score) {
                return b.score - a.score;
            }
            return 0;
        });
    } else {
        let pinnedItems = [];
        let unpinnedItems = [];
        for (let i = 0; i < filtered.length; i++) {
            if (filtered[i].pinned) pinnedItems.push(filtered[i]);
            else unpinnedItems.push(filtered[i]);
        }
        filtered = pinnedItems.concat(unpinnedItems);
    }

    return filtered;
}
