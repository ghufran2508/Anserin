import QtQuick
import "../../"
import "."

// The Horizon Control Center's Overview: the time, the switches, the three levels, and what has come in.
Item {
    id: root
    property var ctrl
    property var actions

    NightSwitches { id: switches; ctrl: root.ctrl; actions: root.actions }
    NightClock { width: parent.width }

    Item {
        id: tiles
        y: 98; width: parent.width; height: 174
        readonly property real cell: width / 5
        HorizonTile { wide: true; width: (parent.width - 10) / 2; tone: Night.shadeMain; icon: "󰖩"; name: "Wi-Fi"; on: root.ctrl.wifiRadioEnabled; note: !on ? "Off" : switches.wifiName || "On"
            onClicked: root.actions.flipWifi(); onRightClicked: root.actions.openNetwork() }
        HorizonTile { wide: true; width: (parent.width - 10) / 2; x: width + 10; tone: Night.shadeCool; icon: "󰂯"; name: "Bluetooth"; on: root.ctrl.btRadioEnabled; note: !on ? "Off" : switches.bluetoothName || "On"
            onClicked: root.actions.flipBluetooth(); onRightClicked: root.actions.openNetwork() }
        Row {
            y: 98
            HorizonTile { width: tiles.cell; tone: Night.shadeCool; icon: "󰀝"; name: "Airplane"; flyOn: true; on: root.ctrl.airplaneOn; onClicked: root.actions.flipAirplane() }
            HorizonTile { width: tiles.cell; tone: Night.shadeWarm; icon: "󰖔"; name: "Night light"; on: root.actions.nightLight; onClicked: root.actions.flipNightLight(); onRightClicked: root.actions.openNightLight() }
            HorizonTile { width: tiles.cell; tone: Night.shadeMint; icon: "󰅶"; name: "Awake"; on: Caffeine.enabled; note: Caffeine.forever ? "" : Caffeine.remainingTimeString
                onClicked: root.actions.flipAwake(); onRightClicked: root.actions.extendAwake() }
            HorizonTile { width: tiles.cell; tone: Night.shadeMain; icon: "󰹑"; name: "Capture"; onClicked: root.actions.capture() }
            HorizonTile { width: tiles.cell; tone: Night.shadeDusk; icon: "󰻂"; name: "Record"; on: root.ctrl.isRecording; note: root.ctrl.recTimeText; onClicked: root.actions.flipRecording() }
        }
    }

    NightLevels { id: levels; y: tiles.y + tiles.height + 14; width: parent.width; desk: switches }
    NightNotes {
        y: levels.y + 140; width: parent.width; height: parent.height - y
    }
}
