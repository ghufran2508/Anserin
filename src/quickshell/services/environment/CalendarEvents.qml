pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../"

// Things happening on a day, for Weather (Minimal)'s calendar: the public holidays and observances of the country
// set in Location, and the user's own events.
// - Holidays come from Google's public holiday calendar for that country (only the country code is sent). They are
//   kept in the cache and fetched again at most once a week, or when the country changes.
// - Own events live in the state folder (calendar/events.json): { events: [{ id, date: "YYYY-MM-DD", time, title }] }.
// Nothing is read or fetched until a page calls use().
Item {
    id: root

    property bool started: false
    readonly property string country: started ? String(Location.countryCode || "").toLowerCase() : ""
    property var holidays: ({})     // "YYYY-MM-DD" → [{ title, note }]
    property var own: []
    readonly property string stateDir: started ? Caching.getStateDir("calendar") : ""
    readonly property string cacheDir: started ? Caching.getCacheDir("calendar") : ""
    readonly property int weekMs: 7 * 24 * 3600 * 1000

    function use() { if (!started) started = true; }

    function pad(n) { return String(n).padStart(2, "0"); }
    function key(y, m, d) { return y + "-" + pad(m + 1) + "-" + pad(d); }

    // holidays first, then own events by time (untimed ones before timed ones)
    function eventsOn(y, m, d) {
        const k = key(y, m, d);
        const out = (holidays[k] || []).map(h => ({ kind: "holiday", title: h.title, note: h.note, time: "", id: "" }));
        const mine = own.filter(e => e.date === k).sort((a, b) => (a.time || "").localeCompare(b.time || ""));
        for (const e of mine) out.push({ kind: "own", title: e.title, note: "", time: e.time || "", id: e.id });
        return out;
    }
    function hasEvents(y, m, d) {
        const k = key(y, m, d);
        return !!holidays[k] || own.some(e => e.date === k);
    }
    function add(y, m, d, title, time) {
        const t = String(title || "").trim();
        if (t === "") return false;
        const tm = /^([01]?\d|2[0-3]):[0-5]\d$/.test(String(time || "").trim()) ? String(time).trim().padStart(5, "0") : "";
        own = own.concat([{ id: Date.now().toString(36) + Math.random().toString(36).slice(2, 6), date: key(y, m, d), time: tm, title: t }]);
        saveOwn();
        return true;
    }
    function remove(id) {
        const next = own.filter(e => e.id !== id);
        if (next.length === own.length) return;
        own = next;
        saveOwn();
    }
    function saveOwn() { ownFile.setText(JSON.stringify({ events: own }, null, 2) + "\n"); }

    function loadOwn(text) {
        let list = [];
        try { list = (JSON.parse(text || "{}").events || []).filter(e => e && e.id && /^\d{4}-\d\d-\d\d$/.test(e.date) && e.title); } catch (e) { list = []; }
        own = list;
    }

    FileView {
        id: ownFile
        path: root.stateDir ? root.stateDir + "/events.json" : ""
        watchChanges: false
        printErrors: false
        atomicWrites: true
        onLoaded: root.loadOwn(typeof ownFile.text === "function" ? ownFile.text() : ownFile.text)
        onLoadFailed: root.own = []
    }

    // ---------- holidays ----------
    function loadHolidays(text) {
        let data = null;
        try { data = JSON.parse(text || "null"); } catch (e) { data = null; }
        if (data && data.country === root.country && data.days) {
            root.holidays = data.days;
            if (Date.now() - Number(data.fetchedAt || 0) < root.weekMs) return;
        } else {
            root.holidays = ({});
        }
        fetchHolidays();
    }
    function fetchHolidays() {
        if (!root.country || fetchProc.running) return;
        fetchProc.forCountry = root.country;
        fetchProc.command = ["curl", "-fsSL", "--max-time", "20",
            "https://calendar.google.com/calendar/ical/en." + root.country + "%23holiday%40group.v.calendar.google.com/public/basic.ics"];
        fetchProc.running = true;
    }
    // the VEVENTs of an .ics file → { "YYYY-MM-DD": [{ title, note }] }, this year and the ones either side only
    function parseIcs(ics) {
        const lines = String(ics || "").replace(/\r?\n[ \t]/g, "").split(/\r?\n/);
        const year = new Date().getFullYear();
        const days = {};
        let ev = null;
        for (const l of lines) {
            if (l === "BEGIN:VEVENT") ev = {};
            else if (l === "END:VEVENT") {
                if (ev && ev.date && ev.title) {
                    const y = Number(ev.date.slice(0, 4));
                    if (y >= year - 1 && y <= year + 1) {
                        const k = ev.date.slice(0, 4) + "-" + ev.date.slice(4, 6) + "-" + ev.date.slice(6, 8);
                        (days[k] = days[k] || []).push({ title: ev.title, note: ev.note || "" });
                    }
                }
                ev = null;
            } else if (ev) {
                if (l.startsWith("DTSTART")) ev.date = l.slice(l.indexOf(":") + 1).slice(0, 8);
                else if (l.startsWith("SUMMARY:")) ev.title = l.slice(8).replace(/\\,/g, ",").replace(/\\;/g, ";").trim();
                else if (l.startsWith("DESCRIPTION:")) {
                    const dsc = l.slice(12);
                    ev.note = /public holiday/i.test(dsc) ? "Public holiday" : (/observance/i.test(dsc) ? "Observance" : "");
                }
            }
        }
        return days;
    }

    FileView {
        id: holFile
        path: root.cacheDir && root.country ? root.cacheDir + "/holidays-" + root.country + ".json" : ""
        watchChanges: false
        printErrors: false
        atomicWrites: true
        onLoaded: root.loadHolidays(typeof holFile.text === "function" ? holFile.text() : holFile.text)
        onLoadFailed: root.loadHolidays("")
    }
    Process {
        id: fetchProc
        property string forCountry: ""
        stdout: StdioCollector { id: icsOut }
        onExited: (code) => {
            if (code !== 0 || forCountry !== root.country) return;     // offline, or the country changed meanwhile
            const days = root.parseIcs(icsOut.text);
            if (Object.keys(days).length === 0) return;
            root.holidays = days;
            holFile.setText(JSON.stringify({ country: forCountry, fetchedAt: Date.now(), days: days }) + "\n");
        }
    }
}
