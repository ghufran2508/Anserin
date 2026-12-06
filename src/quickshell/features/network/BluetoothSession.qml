pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

// The Bluetooth work shared by the Network styles: searching for devices and pairing new ones.
// It is a singleton so that a pairing, or a search still being stopped, outlives the page that began it.
Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool powered: !!adapter && adapter.enabled

    // ---------- the pages that use it ----------
    // 0: not shown, 1: search for devices, 2: search, and new devices may be paired
    property var uses: []
    property int level: 0
    function use(owner, wanted) {
        const list = uses.filter(u => u.owner !== owner);
        if (wanted > 0) list.push({ owner: owner, level: wanted });
        uses = list;
        level = list.reduce((m, u) => Math.max(m, u.level), 0);
        if (scan) startScan();
    }

    // ---------- searching ----------
    readonly property var devices: Bluetooth.devices ? Bluetooth.devices.values : []
    readonly property bool pairing: devices.some(d => d && (d.pairing || d === pairingDevice))
    readonly property bool connecting: pairing || devices.some(d => d && d.state === BluetoothDeviceState.Connecting)
    readonly property bool scan: level > 0 && powered && !connecting
    property bool scanStarted: false     // a search of ours was asked for and not stopped yet
    onScanChanged: if (!scan) stopScan()
    onPoweredChanged: if (!powered) scanStarted = false

    // `discovering` is also true while only another program searches; Quickshell then ignores our start
    function startScan() {
        if (!scan || adapter.discovering) return;
        scanStarted = true;
        adapter.discovering = true;
    }
    // Quickshell ignores a stop until the search has really begun; onDiscoveringChanged stops it then
    function stopScan() {
        if (!scanStarted || !powered || !adapter.discovering) return;
        scanStarted = false;
        adapter.discovering = false;
    }
    Connections {
        target: root.adapter
        function onDiscoveringChanged() { if (!root.scan) root.stopScan(); }
    }
    // the radio was switched on, a connection attempt or another program's search ended, or a start failed
    Timer {
        interval: 1000
        repeat: true
        running: root.scan && !root.adapter?.discovering
        onTriggered: root.startScan()
    }

    // ---------- pairing ----------
    // Without a pairing agent BlueZ turns `Pairable` off: new devices are refused, or forgotten once they disconnect.
    // bluetoothctl's agent is used unless the desktop already has one. It ends with the page (or the running pairing).
    Process {
        running: root.powered && (root.level > 1 || root.pairing)
        command: ["bluetoothctl", "--agent=NoInputNoOutput"]
        stdinEnabled: true               // an open stdin keeps it running
        stdout: SplitParser {}
    }

    property var pairingDevice: null
    function pair(device) {
        pairingDevice = device;
        device.pair();
    }
    // Connect only once Pair has been answered: `paired` turns true earlier, while BlueZ still refuses to connect.
    Connections {
        target: root.pairingDevice
        function onPairingChanged() { if (!root.pairingDevice.pairing) pairSettle.restart(); }
    }
    Timer {
        id: pairSettle
        interval: 300
        onTriggered: {
            const d = root.pairingDevice;
            if (d && (d.paired || d.bonded)) {
                // the link is usually still up from pairing (`connected`) but carries no audio or input yet, and
                // Quickshell will not connect a device that is `connected`
                if (d.connected) Quickshell.execDetached(["timeout", "30", "bluetoothctl", "connect", d.address]);
                else d.connect();
            }
            root.pairingDevice = null;
        }
    }
}
