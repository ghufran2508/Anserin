import QtQuick
import "../../"
import "../panel/pages" as Pages
import "."

// The System page in the night looks: how busy the processor is, its cores, and what else is in use.
Column {
    id: page
    property var hub
    property bool active: false
    Pages.SystemFeed { id: feed; active: page.active; detailed: true }
    readonly property var cores: feed.pCores.concat(feed.eCores)
    onActiveChanged: if (active) Sounds.playSfx("quickactions/usage.wav", 0.25)

    NightRise {
        height: 134
        NightNum { id: busy; x: -6; size: 136; height: 134; text: Math.round(feed.cpu) }
        NightNum { x: busy.x + busy.implicitWidth + 8; y: 14; size: 57; height: 60; weight: Font.Normal; text: "%" }
    }
    NightRise { turn: 1; height: 28; NightText { text: "Processor" + (feed.cpuGhz > 0 ? ", " + feed.cpuGhz.toFixed(2) + " GHz" : "") + (feed.temp > 0 ? ", " + Math.round(feed.temp) + "°C" : ""); color: Night.sub } }
    NightRise {
        turn: 2; height: page.cores.length > 0 ? 158 : 20
        Row {
            y: 24
            width: parent.width; height: 118
            spacing: page.cores.length > 1 ? (width - page.cores.length * each) / (page.cores.length - 1) : 0
            readonly property real each: Math.min(30, (width - 4 * (page.cores.length - 1)) / Math.max(1, page.cores.length))
            id: coreRow
            Repeater {
                model: page.cores.length
                Rectangle {
                    id: core
                    required property int index
                    readonly property real busy: Math.max(0.08, Math.min(0.98, (Number(page.cores[index]) || 0) / 100))
                    width: coreRow.each; height: 118; radius: width / 2
                    property real level: busy
                    Behavior on level { NumberAnimation { duration: 1400; easing.type: Easing.InOutSine } }
                    color: Qt.rgba(1, 1, 1, 0.045)
                    // its light stands as high as it is busy, and fades towards the foot
                    Rectangle {
                        anchors.fill: parent; radius: parent.radius
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.alpha(Night.accent, 0) }
                            GradientStop { position: Math.max(0, 1 - core.level - 0.02); color: Qt.alpha(Night.accent, 0) }
                            GradientStop { position: Math.max(0.001, 1 - core.level); color: Qt.tint(Night.accent, Qt.rgba(1, 1, 1, 0.28)) }
                            GradientStop { position: 1; color: Qt.alpha(Night.accent, 0.12) }
                        }
                    }
                }
            }
        }
    }
    NightRise { turn: 3; height: 48; NightLine { name: "Memory"; value: feed.ramUsedGb.toFixed(1) + " of " + feed.ramTotalGb.toFixed(1) + " GB"; part: feed.ram / 100 } }
    NightRise { turn: 4; visible: feed.gpuCount > 0; height: 48; NightLine { name: "Graphics"; value: feed.gpuPct + "%"; part: feed.gpuPct / 100 } }
    NightRise { turn: 5; height: 48; NightLine { name: "Disk"; value: Math.round(feed.diskUsedGb) + " of " + Math.round(feed.diskTotalGb) + " GB"; part: feed.disk / 100 } }
    NightRise { turn: 6; visible: Boolean(feed.bat && feed.bat.isLaptopBattery); height: 48; NightLine { name: "Battery"; value: feed.batPct + "%, " + feed.batState.toLowerCase(); part: feed.batPct / 100 } }
    NightRise { turn: 6; height: 48; NightLine { name: "Network"; value: feed.netDownText + " down, " + feed.netUpText + " up" } }
}
