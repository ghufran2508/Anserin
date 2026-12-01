.pragma library

function parseAnchors(item) {
    let rawAnchor = item ? (item.anchor || item.anchors) : null;
    let h = null;
    let v = null;

    if (typeof rawAnchor === "string" && rawAnchor.trim() !== "") {
        let s = rawAnchor.toLowerCase().trim().replace(/[-_]/g, " ");
        let parts = s.split(/\s+/);

        if (parts.length === 1) {
            let single = parts[0];
            if (single === "top") {
                v = "top";
                h = "center";
            } else if (single === "bottom") {
                v = "bottom";
                h = "center";
            } else if (single === "left") {
                h = "left";
                v = "center";
            } else if (single === "right") {
                h = "right";
                v = "center";
            } else if (single === "center" || single === "middle") {
                h = "center";
                v = "center";
            }
        } else {
            for (let i = 0; i < parts.length; i++) {
                let p = parts[i];
                if (p === "top" || p === "bottom") {
                    v = p;
                } else if (p === "left" || p === "right") {
                    h = p;
                } else if (p === "center" || p === "middle") {
                    if (!h && !v) {
                        h = "center";
                        v = "center";
                    } else if (!h) {
                        h = "center";
                    } else if (!v) {
                        v = "center";
                    }
                }
            }
        }
    }

    let rawH = item ? (item.anchorH || item.anchorX || item.horizontalAnchor || item.hAnchor || item.anchorHorizontal) : null;
    if (rawH && typeof rawH === "string" && rawH.trim() !== "") {
        let sh = rawH.toLowerCase().trim();
        if (sh === "middle") h = "center";
        else if (sh === "left" || sh === "center" || sh === "right") h = sh;
    }

    let rawV = item ? (item.anchorV || item.anchorY || item.verticalAnchor || item.vAnchor || item.anchorVertical) : null;
    if (rawV && typeof rawV === "string" && rawV.trim() !== "") {
        let sv = rawV.toLowerCase().trim();
        if (sv === "middle") v = "center";
        else if (sv === "top" || sv === "center" || sv === "bottom") v = sv;
    }

    if (!h && !v) return null;
    if (!h) h = "left";
    if (!v) v = "top";

    return { h: h, v: v };
}

function resolveDimension(val, maxVal, defaultVal) {
    if (val === undefined || val === null) return defaultVal;
    if (typeof val === "string" && val.trim().endsWith("%")) {
        let pct = parseFloat(val);
        if (!isNaN(pct)) {
            return Math.round((pct / 100) * maxVal);
        }
    }
    let num = parseFloat(val);
    return (!isNaN(num) && num > 0) ? num : defaultVal;
}

function resolvePosition(item, screenWidth, screenHeight, widgetWidth, widgetHeight, offsets) {
    let sw = (screenWidth && screenWidth > 0) ? screenWidth : 1920;
    let sh = (screenHeight && screenHeight > 0) ? screenHeight : 1080;
    let w = (widgetWidth !== undefined && !isNaN(widgetWidth)) ? widgetWidth : 250;
    let h = (widgetHeight !== undefined && !isNaN(widgetHeight)) ? widgetHeight : 120;

    let isStretchW = !!(item && (item.stretchWidth || item.wStretchWidth));
    let isStretchH = !!(item && (item.stretchHeight || item.wStretchHeight));

    let rawX = 0;
    if (item) {
        if (item.offsetX !== undefined) rawX = item.offsetX;
        else if (item.x !== undefined) rawX = item.x;
        else if (item.wX !== undefined) rawX = item.wX;
    }

    let rawY = 0;
    if (item) {
        if (item.offsetY !== undefined) rawY = item.offsetY;
        else if (item.y !== undefined) rawY = item.y;
        else if (item.wY !== undefined) rawY = item.wY;
    }

    let ox = (typeof rawX === "string" && rawX.trim().endsWith("%")) ? Math.round((parseFloat(rawX) / 100) * sw) : parseFloat(rawX);
    let oy = (typeof rawY === "string" && rawY.trim().endsWith("%")) ? Math.round((parseFloat(rawY) / 100) * sh) : parseFloat(rawY);

    if (isNaN(ox)) ox = 0;
    if (isNaN(oy)) oy = 0;

    let anchors = parseAnchors(item || {});
    if (!anchors) {
        return {
            x: isStretchW ? 0 : Math.round(ox),
            y: isStretchH ? 0 : Math.round(oy)
        };
    }

    let bar = offsets || { top: 0, bottom: 0, left: 0, right: 0 };

    let usableX = isStretchW ? 0 : bar.left;
    let usableY = isStretchH ? 0 : bar.top;
    let usableW = isStretchW ? sw : (sw - bar.left - bar.right);
    let usableH = isStretchH ? sh : (sh - bar.top - bar.bottom);

    let posX = 0;
    if (isStretchW) {
        posX = 0;
    } else if (anchors.h === "right") {
        posX = usableX + usableW - w - ox;
    } else if (anchors.h === "center") {
        posX = usableX + Math.round((usableW - w) / 2) + ox;
    } else {
        posX = usableX + ox;
    }

    let posY = 0;
    if (isStretchH) {
        posY = 0;
    } else if (anchors.v === "bottom") {
        posY = usableY + usableH - h - oy;
    } else if (anchors.v === "center") {
        posY = usableY + Math.round((usableH - h) / 2) + oy;
    } else {
        posY = usableY + oy;
    }

    return {
        x: Math.round(posX),
        y: Math.round(posY)
    };
}
