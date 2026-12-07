pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../"
import "../../ui"

PopupController {
    id: root
    property var bars: ({})
    // Bumped whenever an app is opened (from Launcher or any Hyprland openwindow) so LauncherContent refreshes ranks.
    property int usageRevision: 0
    property var _recent: ({})

    function registerBar(name, window) {
        let next = Object.assign({}, bars);
        next[name] = window;
        bars = next;
    }

    function unregisterBar(name, window) {
        if (bars[name] !== window) return;
        let next = Object.assign({}, bars);
        delete next[name];
        bars = next;
    }

    function recordLaunch(appName) {
        const name = String(appName || "").trim();
        if (name === "") return;
        const now = Date.now();
        if (_recent[name] && (now - _recent[name]) < 4000) return;
        const keys = Object.keys(_recent);
        if (keys.length > 60) {
            const pruned = {};
            for (let i = 0; i < keys.length; i++) {
                if ((now - _recent[keys[i]]) < 10000) pruned[keys[i]] = _recent[keys[i]];
            }
            _recent = pruned;
        }
        _recent[name] = now;
        usageRevision++;
        if (Caching.qsDir) {
            Quickshell.execDetached(["python3", Caching.qsDir + "/features/launcher/app_rank.py", "--log-launch", "--name", name]);
        }
    }

    function _recordWindowClass(cls) {
        const raw = String(cls || "").trim();
        if (raw === "") return;
        const low = raw.toLowerCase();
        if (low === "quickshell" || low === "anserin" || low.indexOf("org.quickshell") === 0) return;
        if (typeof DesktopEntries === "undefined") return;
        let entry = null;
        if (typeof DesktopEntries.heuristicLookup === "function") {
            entry = DesktopEntries.heuristicLookup(raw);
        }
        if (!entry && DesktopEntries.applications && DesktopEntries.applications.values) {
            const vals = DesktopEntries.applications.values;
            for (let i = 0; i < vals.length; i++) {
                const e = vals[i];
                if (!e || e.noDisplay) continue;
                const sc = String(e.startupClass || "").toLowerCase();
                const base = String(e.id || "").toLowerCase().replace(/\.desktop$/, "");
                const nm = String(e.name || "").toLowerCase();
                if (sc === low || base === low || nm === low) { entry = e; break; }
            }
        }
        if (entry && !entry.noDisplay && entry.name) recordLaunch(entry.name);
    }

    Connections {
        target: Hyprland
        ignoreUnknownSignals: true
        function onRawEvent(ev) {
            if (!ev || ev.name !== "openwindow") return;
            let parts = null;
            if (typeof ev.parse === "function") {
                try { parts = ev.parse(4); } catch (e) { parts = null; }
            }
            if (!parts || parts.length < 3) parts = String(ev.data || "").split(",");
            if (parts.length >= 3) root._recordWindowClass(parts[2]);
        }
    }
}
