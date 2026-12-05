.pragma library

// A pressed key -> the name Hyprland binds use. Letters, digits and punctuation come from the key's place on the
// keyboard (its xkb keycode), so SHIFT + 1 is "1" (not "!") and a Thai or other layout still gives the same names
// Hyprland matches. Other keys by Qt key; anything unknown becomes "code:<keycode>", which Hyprland also accepts.

var byCode = {
    10: "1", 11: "2", 12: "3", 13: "4", 14: "5", 15: "6", 16: "7", 17: "8", 18: "9", 19: "0", 20: "minus", 21: "equal",
    24: "Q", 25: "W", 26: "E", 27: "R", 28: "T", 29: "Y", 30: "U", 31: "I", 32: "O", 33: "P",
    34: "bracketleft", 35: "bracketright",
    38: "A", 39: "S", 40: "D", 41: "F", 42: "G", 43: "H", 44: "J", 45: "K", 46: "L", 47: "semicolon", 48: "apostrophe",
    49: "grave", 51: "backslash",
    52: "Z", 53: "X", 54: "C", 55: "V", 56: "B", 57: "N", 58: "M", 59: "comma", 60: "period", 61: "slash", 65: "space"
};

// Qt.Key_* values (stable in Qt 6)
var byKey = {
    0x01000000: "Escape", 0x01000001: "Tab", 0x01000002: "Tab", 0x01000003: "BackSpace", 0x01000004: "Return",
    0x01000005: "Return", 0x01000006: "Insert", 0x01000007: "Delete", 0x01000008: "Pause", 0x01000009: "Print",
    0x01000010: "Home", 0x01000011: "End", 0x01000012: "left", 0x01000013: "up", 0x01000014: "right",
    0x01000015: "down", 0x01000016: "Prior", 0x01000017: "Next", 0x01000055: "Menu",
    0x01000070: "XF86AudioLowerVolume", 0x01000071: "XF86AudioMute", 0x01000072: "XF86AudioRaiseVolume",
    0x01000080: "XF86AudioPlay", 0x01000081: "XF86AudioStop", 0x01000082: "XF86AudioPrev", 0x01000083: "XF86AudioNext",
    0x01000085: "XF86AudioPause", 0x01000086: "XF86AudioPlay", 0x010000b2: "XF86MonBrightnessUp",
    0x010000b3: "XF86MonBrightnessDown", 0x010000cb: "XF86Calculator", 0x010000c9: "XF86HomePage",
    0x010000c1: "XF86Mail", 0x01100000: "XF86AudioMicMute"
};

var bySign = { 0x2c: "comma", 0x2e: "period", 0x2f: "slash", 0x3b: "semicolon", 0x27: "apostrophe", 0x5b: "bracketleft",
               0x5d: "bracketright", 0x5c: "backslash", 0x2d: "minus", 0x3d: "equal", 0x60: "grave", 0x20: "space" };

// modifier keys themselves (only update what is held)
var modifierKeys = {
    0x01000020: "SHIFT", 0x01000021: "CTRL", 0x01000022: "SUPER", 0x01000023: "ALT", 0x01001103: "ALT",
    0x01000053: "SUPER", 0x01000054: "SUPER"
};

function mods(modifiers) {
    var out = [];
    if (modifiers & 0x10000000) out.push("SUPER");   // Qt.MetaModifier
    if (modifiers & 0x04000000) out.push("CTRL");    // Qt.ControlModifier
    if (modifiers & 0x08000000) out.push("ALT");     // Qt.AltModifier
    if (modifiers & 0x02000000) out.push("SHIFT");   // Qt.ShiftModifier
    return out;
}

function modifierName(key) { return modifierKeys[key] || ""; }

function keyName(key, scanCode) {
    if (byCode[scanCode] !== undefined) return byCode[scanCode];
    if (byKey[key] !== undefined) return byKey[key];
    // a keyboard with other keycodes (virtual keyboards): the key's own letter, digit or sign
    if ((key >= 0x30 && key <= 0x39) || (key >= 0x41 && key <= 0x5a)) return String.fromCharCode(key);
    if (bySign[key] !== undefined) return bySign[key];
    if (key >= 0x01000030 && key <= 0x01000047) return "F" + (key - 0x01000030 + 1);   // F1..F24
    if (scanCode > 0) return "code:" + scanCode;
    return "";
}

var mouseNames = { "mouse:272": "LEFT CLICK", "mouse:273": "RIGHT CLICK", "mouse:274": "MIDDLE CLICK",
                   "mouse_down": "WHEEL DOWN", "mouse_up": "WHEEL UP", "mouse_left": "WHEEL LEFT", "mouse_right": "WHEEL RIGHT" };

// "SUPER + SHIFT + 1" -> ["SUPER", "SHIFT", "1"] for the chips; long XF86 names lose their prefix
function parts(keys) {
    return String(keys || "").split("+").map(function (x) { return x.trim(); }).filter(function (x) { return x !== ""; })
        .map(function (x) {
            if (mouseNames[x.toLowerCase()]) return mouseNames[x.toLowerCase()];
            return x.indexOf("XF86") === 0 ? x.slice(4) : (x.length === 1 ? x.toUpperCase() : x);
        });
}
