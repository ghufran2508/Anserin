import QtQuick
import "../../../"
import "../../../ui"

// Duck space password field:
// - Uses Dashboard's PasswordInput for the animated left padlock (swinging shackle + busy spin)
//   and bouncy rounded-square password dots (no right ">" submit button)
// - Wrapped in Duck space's sunlit cosmic glass pill + outer focus/typing halo + reserved CAPS LOCK badge
Item {
    id: root
    property real open: 0
    property bool live: false
    property bool failed: false
    property bool busy: false
    property bool unlocking: false
    property bool capsLock: false
    property bool interactive: true
    property alias reveal: pw.isRevealed
    readonly property bool hasFocus: pw.hasFocus
    readonly property bool inputEnabled: pw.enabled
    signal submitted(string text)
    signal edited()

    function forceInputFocus() { pw.forceInputFocus(); }
    function clear() { pw.clear(); }
    function insertText(str) {
        if (!pw.enabled || pw.isBusy) return;
        pw.insertText(str);
        keyPulseAnim.restart();
    }

    readonly property real fullWidth: Scaler.s(368)
    width: fullWidth
    height: Scaler.s(48)
    visible: open > 0

    property real bob: 0
    property real keyPulse: 0

    readonly property real pillWidth: root.height + (root.fullWidth - root.height) * Math.max(0, root.open)
    readonly property real contentAlpha: root.open >= 0.85 ? (root.open - 0.85) / 0.15 : 0
    readonly property bool focused: pw.hasFocus && root.open >= 1

    Item {
        id: body
        anchors.fill: parent
        transform: Translate { y: root.bob }

        // Outer soft cosmic halo (two lightweight layered rects — zero shader cost)
        Rectangle {
            anchors.centerIn: parent
            width: root.pillWidth + Scaler.s(20) + Scaler.s(6) * root.keyPulse
            height: root.height + Scaler.s(20) + Scaler.s(6) * root.keyPulse
            radius: height / 2
            color: root.failed
                ? Qt.rgba(1.0, 0.45, 0.45, 0.14)
                : (root.unlocking
                    ? Qt.rgba(0.42, 0.80, 1.0, 0.24)
                    : Qt.rgba(0.54, 0.80, 1.0, (root.focused ? 0.08 : 0.03) + 0.11 * root.keyPulse))
            opacity: Math.min(1, root.open * 3)
            Behavior on color { ColorAnimation { duration: 180 } }
        }
        Rectangle {
            anchors.centerIn: parent
            width: root.pillWidth + Scaler.s(8) + Scaler.s(3) * root.keyPulse
            height: root.height + Scaler.s(8) + Scaler.s(3) * root.keyPulse
            radius: height / 2
            color: root.failed
                ? Qt.rgba(1.0, 0.55, 0.55, 0.16)
                : (root.unlocking
                    ? Qt.rgba(0.55, 0.86, 1.0, 0.28)
                    : Qt.rgba(0.70, 0.88, 1.0, (root.focused ? 0.10 : 0.04) + 0.14 * root.keyPulse))
            opacity: Math.min(1, root.open * 3)
            Behavior on color { ColorAnimation { duration: 160 } }
        }

        // Main sunlit space-glass pill container
        Rectangle {
            id: outline
            anchors.centerIn: parent
            width: root.pillWidth
            height: root.height
            radius: height / 2
            clip: true
            opacity: Math.min(1, root.open * 4) * (root.busy ? busyPulse.value : 0.96)
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop {
                    position: 0.0
                    color: root.focused
                        ? Qt.rgba(0.70, 0.86, 1.0, 0.15 + 0.07 * root.keyPulse)
                        : Qt.rgba(0.60, 0.78, 1.0, 0.10)
                }
                GradientStop { position: 0.48; color: Qt.rgba(0.05, 0.08, 0.15, 0.46) }
                GradientStop { position: 1.0; color: Qt.rgba(0.02, 0.03, 0.07, 0.58) }
            }
            border.width: Math.max(1, Scaler.s(2))
            border.color: root.failed
                ? "#ffb4b4"
                : (root.unlocking
                    ? "#8ce0ff"
                    : (root.keyPulse > 0.05
                        ? Qt.rgba(0.84 + 0.16 * (1 - root.keyPulse), 0.94 + 0.06 * (1 - root.keyPulse), 1.0, 0.98)
                        : (root.focused ? Qt.rgba(1, 1, 1, 0.96) : Qt.rgba(0.86, 0.93, 1.0, 0.74))))
            Behavior on border.color { ColorAnimation { duration: 150 } }

            // Dashboard's real PasswordInput: animated left padlock + bouncy rounded-square dots, no ">" button
            PasswordInput {
                id: pw
                anchors.fill: parent
                anchors.margins: Math.max(1, Scaler.s(2))
                opacity: root.contentAlpha
                cornerRadius: height / 2
                showLockIcon: true
                showSubmitButton: false
                lockButtonSize: Math.max(24, Math.round(height - Scaler.s(8)))
                // Mirror left lock-button width on the right so centered dots stay dead-center in the pill
                horizontalPadding: lockButtonSize + 10
                horizontalAlignment: TextInput.AlignHCenter
                fontFamily: ThemeBackend.fontFamily
                fontPixelSize: Math.round(Scaler.s(16))

                baseColor: Qt.rgba(0.04, 0.07, 0.13, 0.36)
                hoverColor: Qt.rgba(0.05, 0.09, 0.16, 0.42)
                focusColor: Qt.rgba(0.06, 0.10, 0.18, 0.46)
                activeColor: Qt.rgba(0.06, 0.10, 0.18, 0.46)
                lockBoxColor: Qt.rgba(1, 1, 1, 0)
                textColor: "#ffffff"
                subTextColor: Qt.rgba(0.92, 0.96, 1.0, 0.92)
                accentColor: "#8ce0ff"
                errorColor: "#ffb4b4"
                busyColor: "#ffd998"

                showCaret: root.interactive
                enabled: root.interactive && root.open >= 1 && !root.busy
                hasError: root.failed
                isBusy: root.busy
                isWidgetVisible: root.live && root.open >= 1

                onAccepted: (finalText) => root.submitted(finalText)
                onTextEdited: {
                    keyPulseAnim.restart();
                    root.edited();
                }
                Keys.onPressed: (ev) => {
                    if (ev.key === Qt.Key_CapsLock) {
                        root.capsLock = !root.capsLock;
                    } else if (ev.text.length === 1) {
                        const ch = ev.text;
                        const shift = (ev.modifiers & Qt.ShiftModifier) !== 0;
                        if (ch >= "A" && ch <= "Z") root.capsLock = !shift;
                        else if (ch >= "a" && ch <= "z") root.capsLock = shift;
                    }
                }
            }

            // Specular top-left sunlit rim line over the pill edge
            Rectangle {
                z: 2
                anchors.top: parent.top
                anchors.topMargin: Math.max(1, Scaler.s(2))
                anchors.left: parent.left
                anchors.leftMargin: parent.height * 0.42
                width: Math.max(0, parent.width * 0.52)
                height: 1
                opacity: (root.focused ? 0.65 : 0.40) + 0.25 * root.keyPulse
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Qt.rgba(1.0, 0.97, 0.90, 0.0) }
                    GradientStop { position: 0.28; color: Qt.rgba(1.0, 0.97, 0.90, 0.92) }
                    GradientStop { position: 0.70; color: Qt.rgba(0.75, 0.90, 1.0, 0.35) }
                    GradientStop { position: 1.0; color: Qt.rgba(0.75, 0.90, 1.0, 0.0) }
                }
            }
        }
    }

    // Reserved CAPS LOCK badge below the pill (reveals via opacity — never shifts layout)
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height + Scaler.s(12) + root.bob
        width: capsRow.implicitWidth + Scaler.s(18)
        height: Scaler.s(24)
        radius: height / 2
        color: Qt.rgba(0.08, 0.07, 0.05, 0.68)
        border.width: 1
        border.color: Qt.rgba(1.0, 0.84, 0.56, 0.55)
        opacity: root.capsLock && root.open >= 0.95 ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 180 } }

        Row {
            id: capsRow
            anchors.centerIn: parent
            spacing: Scaler.s(6)
            Text {
                text: "󰪛"
                font.family: ThemeBackend.iconFont
                font.pixelSize: Math.round(Scaler.s(13))
                color: "#ffd998"
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: "CAPS LOCK"
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Math.round(Scaler.s(11))
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
                color: "#ffe6ba"
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    QtObject { id: busyPulse; property real value: 0.96 }
    SequentialAnimation {
        running: root.busy
        loops: Animation.Infinite
        onStopped: busyPulse.value = 0.96
        NumberAnimation { target: busyPulse; property: "value"; to: 0.42; duration: 520; easing.type: Easing.InOutSine }
        NumberAnimation { target: busyPulse; property: "value"; to: 0.96; duration: 520; easing.type: Easing.InOutSine }
    }

    SequentialAnimation {
        id: keyPulseAnim
        NumberAnimation { target: root; property: "keyPulse"; to: 1; duration: 65; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "keyPulse"; to: 0; duration: 380; easing.type: Easing.OutCubic }
    }

    // Gentle idle float so the field feels alive
    SequentialAnimation {
        running: root.live && root.open >= 1
        loops: Animation.Infinite
        onStopped: root.bob = 0
        NumberAnimation { target: root; property: "bob"; to: -Scaler.s(3); duration: 1600; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "bob"; to: Scaler.s(3); duration: 3200; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "bob"; to: 0; duration: 1600; easing.type: Easing.InOutSine }
    }

    onFailedChanged: if (failed) { pw.clear(); pw.markError(); }
}
