.pragma library

function isSubsequence(sub, str) {
    let i = 0;
    let j = 0;
    while (i < sub.length && j < str.length) {
        if (sub[i] === str[j]) i++;
        j++;
    }
    return i === sub.length;
}

function buildFilteredApps(allApps, rawTrimmed, q) {
    let filtered = [];
    for (let i = 0; i < allApps.length; i++) {
        let app = allApps[i];
        let nameLower = app.name ? app.name.toLowerCase() : "";
        let descLower = app.description ? app.description.toLowerCase() : "";

        let matchQuality = 0;
        let matches = false;

        if (q.length === 0) {
            matches = true;
        } else if (!rawTrimmed.startsWith(">")) {
            if (nameLower === q) {
                matchQuality = 100000;
                matches = true;
            } else if (nameLower.startsWith(q)) {
                matchQuality = 50000;
                matches = true;
            } else if (nameLower.includes(q)) {
                matchQuality = 10000;
                matches = true;
            } else if (descLower.includes(q)) {
                matchQuality = 5000;
                matches = true;
            } else if (isSubsequence(q, nameLower)) {
                matchQuality = 1000;
                matches = true;
            }
        }

        if (matches) {
            filtered.push({
                name: app.name,
                description: app.description,
                desktop_id: app.desktop_id,
                icon: app.icon,
                fontIcon: app.fontIcon || "",
                score: app.score + matchQuality,
                isCommand: false,
                command: "",
                isCalc: false,
                isSearch: false,
                searchUrl: "",
                calcResult: "",
                isWidget: app.isWidget || false,
                widgetTarget: app.widgetTarget || "",
                isFile: false,
                filePath: "",
                isDir: false
            });
        }
    }
    return filtered;
}
