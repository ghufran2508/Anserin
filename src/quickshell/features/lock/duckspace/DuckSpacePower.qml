import QtQuick
import "../../../"
import "../../../ui"

// Duck space power button (bottom right), working like the User page's Hero style: one round button fans the
// actions out above it. Suspend runs on a click; Reboot and Power off fill with water while held and run when
// full. Drawn in Duck space's white outline instead of theme colours. `run(id)` is handled by DuckSpaceLock.
Item {
    id: root
    property bool open: false
    property string hint: ""
    property bool hintDanger: false
    signal run(string id)

    readonly property var actions: [
        { id: "suspend", icon: "󰤄", name: I18n.t("lock.power.suspend"), danger: false },
        { id: "reboot", icon: "󰜉", name: I18n.t("lock.power.reboot"), danger: true },
        { id: "poweroff", icon: "󰐥", name: I18n.t("lock.power.power_off"), danger: true }
    ]
    readonly property int btn: Scaler.s(54)
    readonly property int actSize: Scaler.s(46)
    readonly property int gap: Scaler.s(54)

    width: btn
    height: btn
    onVisibleChanged: if (!visible) { open = false; hint = ""; }

    Text {
        anchors.right: parent.left
        anchors.rightMargin: Scaler.s(14)
        anchors.verticalCenter: parent.verticalCenter
        text: root.hint
        visible: text !== ""
        color: root.hintDanger ? "#ffb4b4" : "#ffffff"
        font.family: ThemeBackend.fontFamily
        font.pixelSize: Scaler.s(14)
    }

    Repeater {
        model: root.actions
        Rectangle {
            id: act
            required property var modelData
            required property int index
            readonly property int order: root.actions.length - index   // nearest the button first
            readonly property bool danger: modelData.danger
            readonly property bool hot: ma.containsMouse || fill > 0
            property real fill: 0
            property int chargeSound: -1
            function stopCharge() { if (chargeSound !== -1) { Sounds.stopSfx(chargeSound); chargeSound = -1; } }
            Component.onDestruction: stopCharge()
            property real flash: 0
            property real bump: 1

            width: root.actSize; height: width; radius: width / 2
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.open ? -order * root.gap : (root.btn - height) / 2
            opacity: root.open ? 1 : 0
            scale: (root.open ? (hot ? 1.1 : 1) : 0.4) * bump
            enabled: root.open
            color: hot ? (danger ? Qt.rgba(1, 0.42, 0.42, 0.35) : Qt.rgba(1, 1, 1, 0.92)) : Qt.rgba(0, 0, 0, 0.35)
            border.width: Math.max(1, Scaler.s(1.5))
            border.color: hot && danger ? "#ffb4b4" : Qt.rgba(1, 1, 1, 0.85)
            Behavior on y { NumberAnimation { duration: 380 + act.order * 40; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            Behavior on opacity { NumberAnimation { duration: 200 + act.order * 40 } }
            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
            Behavior on color { ColorAnimation { duration: 200 } }

            FluidWave {
                anchors.fill: parent
                visible: act.fill > 0
                opacity: 0.95
                radius: width / 2
                fillLevel: act.fill
                waveAmp: act.fill < 0.99 ? 5 * Math.sin(act.fill * Math.PI) : 0
                color1: "#ff9a9a"
                color2: "#7a1f2a"
                NumberAnimation on phase { running: act.fill > 0 && act.fill < 1; loops: Animation.Infinite; from: 0; to: Math.PI * 2; duration: 800 }
            }
            Rectangle { anchors.fill: parent; radius: width / 2; color: "#ffffff"; opacity: act.flash }
            Text {
                anchors.centerIn: parent
                text: act.modelData.icon
                font.family: ThemeBackend.iconFont
                font.pixelSize: Scaler.s(19)
                color: act.hot && !act.danger ? "#05070c" : "#ffffff"
            }

            NumberAnimation { id: fillAnim; target: act; property: "fill"; to: 1; duration: 800 * (1 - act.fill); easing.type: Easing.InSine
                onFinished: {
                    act.stopCharge();
                    if (!ma.pressed) { act.fill = 0; return; }
                    flashAnim.restart(); bumpAnim.restart();
                    Sounds.playSfx("reusables/fillbutton/button.wav");
                    act.fill = 0;
                    root.hint = "";
                    runLater.restart();
                } }
            NumberAnimation { id: drainAnim; target: act; property: "fill"; to: 0; duration: 1500 * act.fill; easing.type: Easing.OutQuad }
            SequentialAnimation { id: flashAnim
                PropertyAction { target: act; property: "flash"; value: 0.6 }
                NumberAnimation { target: act; property: "flash"; to: 0; duration: 500; easing.type: Easing.OutExpo } }
            SequentialAnimation { id: bumpAnim
                NumberAnimation { target: act; property: "bump"; to: 1.15; duration: 200; easing.type: Easing.OutBack }
                NumberAnimation { target: act; property: "bump"; to: 1; duration: 600; easing.type: Easing.OutQuint } }

            // lets the flash show before the action runs
            Timer { id: runLater; interval: 350; onTriggered: { root.open = false; root.run(act.modelData.id); } }
            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onContainsMouseChanged: {
                    const label = act.modelData.name;
                    if (containsMouse) { root.hint = label; root.hintDanger = act.danger; }
                    else if (root.hint === label) root.hint = "";
                }
                onPressed: if (act.danger) {
                    act.stopCharge();
                    act.chargeSound = Sounds.playUntilStopped("reusables/fillbutton/charge_loop.wav", 0.6, false);
                    drainAnim.stop(); fillAnim.restart();
                }
                onReleased: if (act.danger && fillAnim.running) { act.stopCharge(); fillAnim.stop(); drainAnim.restart(); }
                onCanceled: if (act.danger) { act.stopCharge(); fillAnim.stop(); drainAnim.restart(); }
                onClicked: if (!act.danger) { Sounds.playSfx("system/quick_click.wav"); root.open = false; root.hint = ""; root.run(act.modelData.id); }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.open ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
        border.width: Math.max(1, Scaler.s(2))
        border.color: Qt.rgba(1, 1, 1, mainMa.containsMouse || root.open ? 1 : 0.8)
        scale: mainMa.pressed ? 0.92 : (mainMa.containsMouse ? 1.06 : 1)
        rotation: root.open ? 90 : 0
        Behavior on color { ColorAnimation { duration: 200 } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutQuint } }
        Behavior on rotation { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
        Text {
            anchors.centerIn: parent
            text: root.open ? "󰅖" : "󰐥"
            font.family: ThemeBackend.iconFont
            font.pixelSize: Scaler.s(22)
            color: "#ffffff"
        }
        MouseArea {
            id: mainMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { Sounds.playSfx("system/quick_click.wav"); root.open = !root.open; root.hint = ""; }
        }
    }
}
