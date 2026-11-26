.pragma library

function resolveTargetScreen(popupScreenName, launcherController, hyprland, toplevelManager, currentScreen, screens) {
    if (popupScreenName) return launcherController.getScreen(popupScreenName);
    try {
        if (hyprland && hyprland.focusedMonitor) {
            let monName = hyprland.focusedMonitor.name;
            let list = screens || [];
            let len = list.length !== undefined ? list.length : (list.count !== undefined ? list.count : 0);
            for (let i = 0; i < len; i++) {
                let s = list[i] !== undefined ? list[i] : list.get(i);
                if (s && s.name === monName) return s;
            }
        }
    } catch (e) {}

    try {
        if (toplevelManager && toplevelManager.activeToplevel && toplevelManager.activeToplevel.screens && toplevelManager.activeToplevel.screens.length > 0) {
            return toplevelManager.activeToplevel.screens[0];
        }
    } catch (e) {}

    if (currentScreen) return currentScreen;
    return (screens && (screens.length > 0 || screens.count > 0))
        ? (screens[0] || screens.get(0))
        : null;
}

function recenterX(t, dynW) {
    let originalCenterX = t.rx + Math.floor(t.w / 2);
    return Math.floor(originalCenterX - (dynW / 2));
}

function adjustLayoutForHiddenBar(name, result, effHidden, bp, scale, winW, winH) {
    if (!result) return null;
    let isFixed = (name === "wallpaper" || name === "notifications" || name === "system" || name === "controlcenter" || name === "blankpanel" || name === "hidden");
    if (!effHidden || isFixed) return result;

    let offsetAdjustment = Math.round(46 * scale);
    let adjusted = {
        w: result.w,
        h: result.h,
        rx: result.rx,
        ry: result.ry,
        comp: result.comp,
        draggable: result.draggable
    };

    if (bp === "top") {
        adjusted.ry = Math.max(Math.round(6 * scale), result.ry - offsetAdjustment);
    } else if (bp === "bottom") {
        adjusted.ry = Math.min(winH - result.h - Math.round(6 * scale), result.ry + offsetAdjustment);
    } else if (bp === "left" && name !== "calendar" && name !== "dashboard") {
        adjusted.rx = Math.max(Math.round(6 * scale), result.rx - offsetAdjustment);
    } else if (bp === "right" && name !== "calendar" && name !== "dashboard") {
        adjusted.rx = Math.min(winW - result.w - Math.round(6 * scale), result.rx + offsetAdjustment);
    }
    return adjusted;
}
