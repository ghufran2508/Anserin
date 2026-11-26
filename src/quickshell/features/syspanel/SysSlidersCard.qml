import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../"
import "../../ui"

// Volume & brightness sliders card for SystemPanel.
Rectangle {
    id: slidersBox
    property var panel
    property var volSync
    property var briSync
    property alias volSlider: volSlider
    property alias briSlider: briSlider

    Layout.fillWidth: true
    Layout.preferredHeight: slidersCol.implicitHeight + panel.s(20)
    Layout.maximumHeight: slidersCol.implicitHeight + panel.s(20)
    radius: panel.boxRadius
    color: (tileGlass3.active ? "transparent" : Qt.darker(ThemeBackend.surface0, 1.04))
    GlassFill { id: tileGlass3; anchors.fill: parent; radius: parent.radius; tintColor: ThemeBackend.surface0; tintAmount: ThemeBackend.glassTint; sharp: true; frost: ThemeBackend.glassFrost; rim: 0.9; z: -1 }
    opacity: panel.introSliders
    transform: Translate { x: (slidersBox.panel.isLeftAnchored ? -slidersBox.panel.rowSlideDistance : slidersBox.panel.rowSlideDistance) * (1.0 - slidersBox.panel.introSliders) }

    ColumnLayout {
        id: slidersCol
        anchors.fill: parent
        anchors.margins: slidersBox.panel.s(12)
        spacing: slidersBox.panel.s(6)

        RowLayout {
            Layout.fillWidth: true
            spacing: slidersBox.panel.s(10)

            IconButton {
                Layout.alignment: Qt.AlignVCenter
                size: slidersBox.panel.s(26)
                cornerRadius: slidersBox.panel.s(8)
                buttonIcon: slidersBox.panel.sysMuted || slidersBox.panel.sysVolume === 0 ? "󰖁" : (slidersBox.panel.sysVolume > 50 ? "󰕾" : "󰖀")
                iconFontSize: slidersBox.panel.s(15)
                accentColor: ThemeBackend.surface1
                textColor: isHoveredOrHighlighted ? ThemeBackend.text : (slidersBox.panel.sysMuted ? ThemeBackend.overlay0 : slidersBox.panel.volColor)
                onClicked: {
                    if (Audio.defaultSink) Audio.toggleMute(Audio.defaultSink);
                }
            }

            Timer {
                id: volCmdThrottle
                interval: 50
                property int targetPct: -1
                onTriggered: {
                    if (targetPct >= 0) {
                        if (targetPct > 0 && slidersBox.panel.sysMuted) {
                            if (Audio.defaultSink && Audio.defaultSink.audio && Audio.defaultSink.audio.muted) {
                                Audio.toggleMute(Audio.defaultSink);
                            }
                        }
                        if (Audio.defaultSink) Audio.setVolume(Audio.defaultSink, targetPct);
                        targetPct = -1;
                    }
                }
            }

            Draggable {
                id: volSlider
                Layout.fillWidth: true
                implicitHeight: slidersBox.panel.s(18)
                from: 0.0
                to: 100.0
                stepSize: 1.0
                showValueBubble: true
                valueFormatter: function(v) { return Math.round(v) }
                value: slidersBox.panel.sysVolume
                backgroundColor: ThemeBackend.surface1
                accentColor: slidersBox.panel.sysMuted ? ThemeBackend.surface2 : slidersBox.panel.volColor
                gradColor1: slidersBox.panel.sysMuted ? ThemeBackend.surface2 : slidersBox.panel.volColor
                gradColor2: slidersBox.panel.sysMuted ? ThemeBackend.surface2 : Qt.lighter(slidersBox.panel.volColor, 1.05)
                gradColor3: slidersBox.panel.sysMuted ? ThemeBackend.surface2 : Qt.lighter(slidersBox.panel.volColor, 1.10)
                cornerRadius: slidersBox.panel.s(6)
                handleSize: slidersBox.panel.s(22)
                handleColor: slidersBox.panel.sysMuted ? ThemeBackend.overlay0 : Qt.lighter(slidersBox.panel.volColor, 1.15)
                handleHoverColor: slidersBox.panel.sysMuted ? ThemeBackend.subtext0 : Qt.lighter(slidersBox.panel.volColor, 1.5)
                handleDragColor: slidersBox.panel.sysMuted ? ThemeBackend.text : Qt.lighter(slidersBox.panel.volColor, 1.45)
                handleBorderColor: Qt.rgba(0, 0, 0, 0.2)

                onDragStarted: {
                    slidersBox.volSync.stop();
                    slidersBox.panel.isDraggingVol = true;
                }
                onDragFinished: {
                    if (volCmdThrottle.running && volCmdThrottle.targetPct >= 0) {
                        volCmdThrottle.stop();
                        if (volCmdThrottle.targetPct > 0 && slidersBox.panel.sysMuted) {
                            if (Audio.defaultSink && Audio.defaultSink.audio && Audio.defaultSink.audio.muted) {
                                Audio.toggleMute(Audio.defaultSink);
                            }
                        }
                        if (Audio.defaultSink) Audio.setVolume(Audio.defaultSink, volCmdThrottle.targetPct);
                        volCmdThrottle.targetPct = -1;
                    }
                    slidersBox.volSync.restart();
                }
                onMoved: (val) => {
                    let pct = Math.max(0, Math.min(100, Math.round(val)));
                    volSlider.value = pct;
                    volCmdThrottle.targetPct = pct;
                    if (!volCmdThrottle.running) volCmdThrottle.start();
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: slidersBox.panel.s(10)

            IconButton {
                Layout.alignment: Qt.AlignVCenter
                size: slidersBox.panel.s(26)
                cornerRadius: slidersBox.panel.s(8)
                buttonIcon: slidersBox.panel.sysBrightness > 66 ? "󰃠" : (slidersBox.panel.sysBrightness > 33 ? "󰃟" : "󰃞")
                iconFontSize: slidersBox.panel.s(15)
                accentColor: ThemeBackend.surface1
                textColor: isHoveredOrHighlighted ? ThemeBackend.text : slidersBox.panel.briColor
                onClicked: {
                    briCmdThrottle.stop();
                    briCmdThrottle.targetPct = -1;
                    let target = slidersBox.panel.sysBrightness > 0 ? 0 : 100;
                    slidersBox.panel.sysBrightness = target;
                    Quickshell.execDetached(["bash", Caching.qsDir + "/../scripts/brightness.sh", "set", target.toString()]);
                }
            }

            Timer {
                id: briCmdThrottle
                interval: 400
                property int targetPct: -1
                onTriggered: {
                    if (targetPct >= 0) {
                        Quickshell.execDetached(["bash", Caching.qsDir + "/../scripts/brightness.sh", "set", targetPct.toString()]);
                        targetPct = -1;
                    }
                }
            }

            Draggable {
                id: briSlider
                Layout.fillWidth: true
                implicitHeight: slidersBox.panel.s(18)
                from: 0.0
                to: 100.0
                stepSize: 1.0
                showValueBubble: true
                valueFormatter: function(v) { return Math.round(v) }
                value: slidersBox.panel.sysBrightness
                backgroundColor: ThemeBackend.surface1
                accentColor: slidersBox.panel.briColor
                gradColor1: slidersBox.panel.briColor
                gradColor2: Qt.lighter(slidersBox.panel.briColor, 1.05)
                gradColor3: Qt.lighter(slidersBox.panel.briColor, 1.10)
                cornerRadius: slidersBox.panel.s(6)
                handleSize: slidersBox.panel.s(22)
                handleColor: Qt.lighter(slidersBox.panel.briColor, 1.15)
                handleHoverColor: Qt.lighter(slidersBox.panel.briColor, 1.3)
                handleDragColor: Qt.lighter(slidersBox.panel.briColor, 1.45)
                handleBorderColor: Qt.rgba(0, 0, 0, 0.2)

                onDragStarted: {
                    slidersBox.briSync.stop();
                    slidersBox.panel.isDraggingBri = true;
                }
                onDragFinished: {
                    if (briCmdThrottle.targetPct >= 0) {
                        briCmdThrottle.stop();
                        Quickshell.execDetached(["bash", Caching.qsDir + "/../scripts/brightness.sh", "set", briCmdThrottle.targetPct.toString()]);
                        briCmdThrottle.targetPct = -1;
                    }
                    slidersBox.briSync.restart();
                }
                onMoved: (val) => {
                    let pct = Math.max(0, Math.min(100, Math.round(val)));
                    slidersBox.panel.sysBrightness = pct;
                    briSlider.value = pct;
                    briCmdThrottle.targetPct = pct;
                    if (!briSlider.isDragging) briCmdThrottle.restart();
                }
            }
        }
    }
}
