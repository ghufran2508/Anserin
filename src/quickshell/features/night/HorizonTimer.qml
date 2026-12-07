import QtQuick
import "../../"
import "."

// The Timer page in the night looks: the timer, the stopwatch and the pomodoro (TimerState keeps the time).
Column {
    id: page
    property var hub
    property bool active: false
    readonly property int mode: TimerState.activeMode
    readonly property bool going: mode === 0 ? TimerState.timerTargetEpoch > 0 : mode === 1 ? TimerState.swStartEpoch > 0 : TimerState.pomoTargetEpoch > 0
    readonly property int pomoTotal: (TimerState.pomoState === 0 ? TimerState.pomoWorkLimit : TimerState.pomoState === 1 ? TimerState.pomoShortBreakLimit : TimerState.pomoLongBreakLimit) * 60000
    readonly property real part: mode === 0 ? TimerState.timerRemainingMs / Math.max(1, TimerState.timerPresetMs) : mode === 1 ? (TimerState.swDisplayMs % 60000) / 60000 : TimerState.pomoRemainingMs / Math.max(1, pomoTotal)
    readonly property int lit: mode === 1 ? Math.floor(part * 60) : Math.ceil(Math.min(1, part) * 60)
    property bool setting: false
    property int prevLit: -1
    onLitChanged: {
        if (!active || !visible || prevLit < 0) { prevLit = lit; return; }
        if (going && mode !== 1 && prevLit > lit && prevLit - lit <= 3) {
            const tick = tickRep.itemAt(lit);
            if (tick) for (let i = 0; i < 4; i++) Night.fx(tick, 1, tick.height / 2, (l, x, y) => l.dust(x, y, 24, 0.85));
        }
        if (mode !== 1 && lit === 0 && prevLit > 0) {
            for (let i = 0; i < tickRep.count; i += 4) {
                const t = tickRep.itemAt(i);
                if (t) Night.burst(t, 1, t.height / 2, 2, 130, 6);
            }
        }
        prevLit = lit;
    }
    Component.onCompleted: { TimerState.ensureLoaded(); prevLit = lit; }
    function keep() { TimerState.saveFullState(); TimerState.updateExportedState(); }
    function preset(min) {
        TimerState.timerTargetEpoch = 0;
        TimerState.timerPresetMs = Math.max(0, min) * 60000;
        TimerState.timerRemainingMs = TimerState.timerPresetMs;
        clockPop.restart();
        keep();
    }
    function again() {
        if (mode === 0) { TimerState.timerTargetEpoch = 0; TimerState.timerRemainingMs = TimerState.timerPresetMs; }
        else if (mode === 1) { TimerState.swStartEpoch = 0; TimerState.swAccumulatedMs = 0; TimerState.swLapData = []; TimerState.swDisplayMs = 0; }
        keep();
    }
    function lap() {
        const at = TimerState.swDisplayMs, all = TimerState.swLapData, last = all.length > 0 ? all[all.length - 1].total : 0;
        TimerState.swLapData = all.concat([{ total: at, diff: at - last }]);
        keep();
    }
    function skip() {
        TimerState.pomoTargetEpoch = 0;
        TimerState.notify(I18n.t("quickactions.timer.notification.pomo_skipped_title"),
                          I18n.t("quickactions.timer.notification.pomo_skipped_" + (TimerState.pomoState === 0 ? "focus" : "break") + "_body"), "media-skip-forward");
        TimerState.handleSessionComplete();
    }
    Shortcut { enabled: page.active; sequences: ["Return", "Enter"]; onActivated: TimerState.toggleMode() }

    NightRise {
        height: 50
        Row {
            x: -13; spacing: 4
            Repeater {
                model: ["Timer", "Stopwatch", "Pomodoro"]
                NightButton { required property string modelData; required property int index; text: modelData; on: index === page.mode; onClicked: if (!on) { TimerState.activeMode = index; page.setting = false; page.keep(); } }
            }
        }
    }
    NightRise {
        turn: 1; height: 134
        NightNum {
            id: clockNum
            x: -4; height: 134
            size: text.length > 8 ? 84 : text.length > 5 ? 100 : 136
            text: page.mode === 0 ? TimerState.formatTime(TimerState.timerRemainingMs, false) : page.mode === 1 ? TimerState.formatTime(TimerState.swDisplayMs, true) : TimerState.formatTime(TimerState.pomoRemainingMs, false)
            SequentialAnimation {
                id: clockPop
                ParallelAnimation {
                    NumberAnimation { target: clockNum; property: "scale"; from: 1; to: 0.96; duration: 130; easing.type: Easing.OutQuad }
                    NumberAnimation { target: clockNum; property: "opacity"; from: 0.45; to: 1; duration: 280 }
                }
                NumberAnimation { target: clockNum; property: "scale"; to: 1; duration: 240; easing.type: Easing.OutBack }
            }
        }
        // the wheel over the time: a minute more or less, while the timer is not running
        WheelHandler {
            enabled: page.mode === 0 && !page.going
            onWheel: (e) => { const m = Math.round(TimerState.timerPresetMs / 60000) + (e.angleDelta.y > 0 ? 1 : -1); page.preset(Math.max(1, Math.min(600, m))); }
        }
    }
    NightRise {
        turn: 2; height: 88
        Row {
            y: 20
            width: parent.width; height: 34
            spacing: (width - 60 * 2) / 59
            Repeater {
                id: tickRep
                model: 60
                Rectangle {
                    required property int index
                    anchors.bottom: parent.bottom
                    width: 2; radius: 1; height: index % 5 === 0 ? 34 : 18
                    color: index < page.lit ? Night.accent : Night.hair
                    Behavior on color { ColorAnimation { duration: 300 } }
                }
            }
        }
    }
    NightRise {
        turn: 3; visible: page.mode === 0; height: 50
        Row {
            width: parent.width; spacing: 6
            Repeater {
                model: [1, 5, 10, 25, 60]
                NightButton { required property int modelData; width: (parent.width - 24) / 5; height: 44; hug: 4; textSize: 15; text: modelData + " min"; on: TimerState.timerPresetMs === modelData * 60000; onClicked: page.preset(modelData) }
            }
        }
    }
    NightRise {
        turn: 3; visible: page.mode === 1; height: Math.max(28, Math.min(4, TimerState.swLapData.length) * 40)
        Column {
            width: parent.width
            NightText { visible: TimerState.swLapData.length === 0; text: "No laps yet"; color: Night.sub }
            Repeater {
                model: TimerState.swLapData.slice(-4).reverse()
                NightLine { required property var modelData; required property int index; width: page.width; name: "Lap " + (TimerState.swLapData.length - index); mid: "+" + TimerState.formatTime(modelData.diff, true); value: TimerState.formatTime(modelData.total, true) }
            }
        }
    }
    NightRise {
        turn: 3; visible: page.mode === 2; height: page.setting ? 4 * 44 : 28
        NightText { visible: !page.setting; text: (TimerState.pomoState === 0 ? "Focus" : TimerState.pomoState === 1 ? "Short break" : "Long break") + ", " + TimerState.pomoSessionsCount + " of " + TimerState.pomoTargetSessions + " done"; color: Night.sub }
        Column {
            visible: page.setting
            width: parent.width
            Repeater {
                model: [{ n: "Focus", k: "pomoWorkLimit", s: 5, a: 5, b: 60, u: " min" }, { n: "Short break", k: "pomoShortBreakLimit", s: 1, a: 1, b: 15, u: " min" }, { n: "Long break", k: "pomoLongBreakLimit", s: 5, a: 5, b: 45, u: " min" }, { n: "Rounds", k: "pomoTargetSessions", s: 1, a: 1, b: 10, u: "" }]
                Item {
                    id: setRow
                    required property var modelData
                    function by(d) { TimerState[modelData.k] = Math.max(modelData.a, Math.min(modelData.b, TimerState[modelData.k] + d * modelData.s)); page.keep(); }
                    width: page.width; height: 44
                    NightText { anchors.verticalCenter: parent.verticalCenter; text: setRow.modelData.n }
                    Row {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        NightButton { width: 40; icon: "󰍴"; onClicked: setRow.by(-1) }
                        NightText { width: 70; height: 38; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: TimerState[setRow.modelData.k] + setRow.modelData.u; weight: Font.Medium }
                        NightButton { width: 40; icon: "󰐕"; onClicked: setRow.by(1) }
                    }
                }
            }
        }
    }
    Item { width: 1; height: 14 }
    NightRise {
        turn: 4; height: 58
        Rectangle {
            id: start
            width: parent.width - side.width; height: 58; radius: 29
            color: startArea.containsMouse ? "#ffffff" : Night.text
            scale: startArea.pressed ? 0.98 : startArea.containsMouse ? 1.012 : 1
            Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
            NightText { anchors.centerIn: parent; text: page.going ? "Pause" : "Start"; font.pixelSize: 17; weight: Font.DemiBold; color: Night.ink }
            MouseArea { id: startArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { page.setting = false; if (page.mode !== 0 || page.going || TimerState.timerRemainingMs > 0 || TimerState.timerPresetMs > 0) TimerState.toggleMode(); } }
        }
        Row {
            id: side
            anchors.right: parent.right
            leftPadding: 8
            NightButton { visible: page.mode === 0; width: 58; height: 58; icon: "󰑓"; onClicked: page.again() }
            NightButton { visible: page.mode === 1; width: 58; height: 58; icon: page.going ? "󰈻" : "󰑓"; onClicked: page.going ? page.lap() : page.again() }
            NightButton { visible: page.mode === 2; width: 58; height: 58; icon: "󰒓"; on: page.setting; onClicked: page.setting = !page.setting }
            NightButton { visible: page.mode === 2; width: 58; height: 58; icon: "󰒭"; onClicked: page.skip() }
        }
    }
}
