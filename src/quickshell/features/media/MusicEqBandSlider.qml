import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import "../../"

Item {
    id: sliderDelegate
    property var hostRoot: null
    property int itemIndex: 0
    property int bandIdx: 1
    property string bandLabel: ""
    property real rowWidth: 0
    property real rowHeight: 0

    readonly property alias control: eqSlider
    readonly property bool isM3: hostRoot ? (hostRoot.appearance === "m3") : false
    function s(v) { return hostRoot ? hostRoot.s(v) : Scaler.s(v); }

    x: isM3 ? 0 : itemIndex * rowWidth / 10
    y: isM3 ? itemIndex * rowHeight / 10 : 0
    width: isM3 ? rowWidth : rowWidth / 10
    height: isM3 ? rowHeight / 10 : rowHeight

    readonly property real introOffset: (s(25) + itemIndex * s(7)) * (1 - (hostRoot ? hostRoot.introEqSliders : 1))
    opacity: hostRoot ? hostRoot.introEqSliders : 1
    transform: Translate { y: sliderDelegate.introOffset }

    property real dist: (hostRoot ? hostRoot.eqLightningProgress : 0) - (bandIdx - 1)
    property real hitPulse: dist >= 0 && dist < 1.0 ? Math.sin(dist * Math.PI) : 0.0

    property real trackPulse: 0.0
    property real ringPulse: 0.0
    property real flashFade: 0.0
    property bool hasFired: false

    onDistChanged: {
        if (dist <= 0.05) {
            hasFired = false;
        } else if (dist > 0.4 && !hasFired) {
            hasFired = true;
            trackPulseAnim.restart();
            ringPulseAnim.restart();
            flashFadeAnim.restart();
        }
    }

    SequentialAnimation {
        id: trackPulseAnim
        NumberAnimation { target: sliderDelegate; property: "trackPulse"; from: 0.0; to: 1.0; duration: 1000; easing.type: Easing.OutQuart }
    }
    SequentialAnimation {
        id: ringPulseAnim
        NumberAnimation { target: sliderDelegate; property: "ringPulse"; from: 1.0; to: 0.0; duration: 1500; easing.type: Easing.OutExpo }
    }
    SequentialAnimation {
        id: flashFadeAnim
        NumberAnimation { target: sliderDelegate; property: "flashFade"; from: 1.0; to: 0.0; duration: 1500; easing.type: Easing.OutSine }
    }

    GridLayout {
        anchors.fill: parent
        columns: sliderDelegate.isM3 ? 2 : 1
        columnSpacing: sliderDelegate.s(8)
        rowSpacing: sliderDelegate.s(4)

        Slider {
            id: eqSlider
            enabled: sliderDelegate.hostRoot ? sliderDelegate.hostRoot.manualEqEnabled : false
            objectName: "music-eq-band-" + sliderDelegate.bandIdx
            Layout.column: sliderDelegate.isM3 ? 1 : 0
            Layout.row: 0
            Layout.fillHeight: !sliderDelegate.isM3
            Layout.maximumHeight: sliderDelegate.isM3 ? sliderDelegate.s(22) : Infinity
            Layout.minimumHeight: 0
            Layout.fillWidth: sliderDelegate.isM3
            Layout.alignment: Qt.AlignHCenter
            orientation: sliderDelegate.isM3 ? Qt.Horizontal : Qt.Vertical
            from: -12; to: 12
            stepSize: 1
            hoverEnabled: true

            Connections {
                target: sliderDelegate.hostRoot
                function onEqDataChanged() {
                    if (!eqSlider.pressed && sliderDelegate.hostRoot && sliderDelegate.hostRoot.eqData && sliderDelegate.hostRoot.eqData["b" + sliderDelegate.bandIdx] !== undefined) {
                        var p = Number(sliderDelegate.hostRoot.eqData["b" + sliderDelegate.bandIdx]);
                        if (!isNaN(p)) eqSlider.value = p;
                    }
                }
            }

            Behavior on value {
                enabled: !eqSlider.pressed
                NumberAnimation { duration: 350; easing.type: Easing.OutQuart }
            }

            onPressedChanged: {
                if (!pressed && sliderDelegate.hostRoot) sliderDelegate.hostRoot.setEqBand(sliderDelegate.bandIdx, Math.round(value));
            }

            background: Rectangle {
                id: trackBg
                readonly property color eqAccent: sliderDelegate.hostRoot ? sliderDelegate.hostRoot.eqAccentColor : ThemeBackend.mauve
                readonly property real lFade: sliderDelegate.hostRoot ? sliderDelegate.hostRoot.eqLightningFade : 1.0
                x: eqSlider.horizontal ? eqSlider.leftPadding : eqSlider.leftPadding + (eqSlider.availableWidth - width) / 2
                y: eqSlider.horizontal ? eqSlider.topPadding + (eqSlider.availableHeight - height) / 2 : eqSlider.topPadding
                implicitWidth: sliderDelegate.s(eqSlider.horizontal ? 130 : 12)
                implicitHeight: sliderDelegate.s(eqSlider.horizontal ? 12 : 130)
                width: eqSlider.horizontal ? eqSlider.availableWidth : sliderDelegate.s(12)
                height: eqSlider.horizontal ? sliderDelegate.s(12) : eqSlider.availableHeight
                radius: ThemeBackend.borderRadius
                color: Qt.rgba((ThemeBackend.surface0 ? ThemeBackend.surface0.r : 0.2), (ThemeBackend.surface0 ? ThemeBackend.surface0.g : 0.2), (ThemeBackend.surface0 ? ThemeBackend.surface0.b : 0.3), 0.7)

                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true; shadowColor: "#000000"; shadowOpacity: 0.9; shadowBlur: 0.5; shadowVerticalOffset: 1
                }

                Rectangle {
                    z: -1
                    anchors.centerIn: parent
                    width: parent.width + sliderDelegate.s(17) + sliderDelegate.ringPulse * sliderDelegate.s(34)
                    height: parent.height + sliderDelegate.s(17) + sliderDelegate.ringPulse * sliderDelegate.s(51)
                    radius: parent.radius + sliderDelegate.s(8) + sliderDelegate.ringPulse * sliderDelegate.s(17)
                    color: "transparent"
                    border.color: trackBg.eqAccent
                    border.width: sliderDelegate.s(2) + sliderDelegate.ringPulse * sliderDelegate.s(4)
                    opacity: sliderDelegate.ringPulse * 0.8 * (1.0 - trackBg.lFade)
                    layer.enabled: true
                    layer.effect: MultiEffect { blurEnabled: true; blurMax: 32; blur: 1.0 }
                }

                Item {
                    width: eqSlider.horizontal ? eqSlider.visualPosition * parent.width : parent.width
                    height: eqSlider.horizontal ? parent.height : (1 - eqSlider.visualPosition) * parent.height
                    y: eqSlider.horizontal ? 0 : eqSlider.visualPosition * parent.height

                    layer.enabled: true
                    layer.effect: MultiEffect { maskEnabled: true; maskSource: eqFillMask }

                    Rectangle {
                        id: eqFillMask
                        anchors.fill: parent
                        radius: ThemeBackend.borderRadius
                        visible: false
                        layer.enabled: true
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: trackBg.eqAccent

                        Rectangle {
                            anchors.fill: parent
                            opacity: sliderDelegate.flashFade
                            gradient: Gradient {
                                orientation: eqSlider.horizontal ? Gradient.Horizontal : Gradient.Vertical
                                GradientStop { position: 0.0; color: Qt.lighter(trackBg.eqAccent, 1.3) }
                                GradientStop { position: 0.5; color: trackBg.eqAccent }
                                GradientStop { position: 1.0; color: "transparent" }
                            }
                        }

                        Rectangle {
                            width: eqSlider.horizontal ? sliderDelegate.s(70) : parent.width
                            height: eqSlider.horizontal ? parent.height : sliderDelegate.s(70)
                            x: eqSlider.horizontal ? (sliderDelegate.trackPulse * (parent.width + width)) - width : 0
                            y: eqSlider.horizontal ? 0 : (sliderDelegate.trackPulse * (parent.height + height)) - height
                            opacity: Math.sin(sliderDelegate.trackPulse * Math.PI) * 2.0 * (1.0 - trackBg.lFade)

                            gradient: Gradient {
                                orientation: eqSlider.horizontal ? Gradient.Horizontal : Gradient.Vertical
                                GradientStop { position: 0.0; color: "transparent" }
                                GradientStop { position: 0.2; color: trackBg.eqAccent }
                                GradientStop { position: 0.5; color: ThemeBackend.text || "#ffffff" }
                                GradientStop { position: 0.8; color: Qt.lighter(trackBg.eqAccent, 1.2) }
                                GradientStop { position: 1.0; color: "transparent" }
                            }

                            layer.enabled: true
                            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: trackBg.eqAccent; shadowBlur: 1.0; shadowOpacity: 1.0 }
                        }
                    }
                }
            }

            handle: Rectangle {
                id: eqHandle
                readonly property color eqAccent: sliderDelegate.hostRoot ? sliderDelegate.hostRoot.eqAccentColor : ThemeBackend.mauve
                readonly property real lFade: sliderDelegate.hostRoot ? sliderDelegate.hostRoot.eqLightningFade : 1.0
                x: eqSlider.leftPadding + (eqSlider.horizontal ? eqSlider.visualPosition * (eqSlider.availableWidth - width) : (eqSlider.availableWidth - width) / 2)
                y: eqSlider.topPadding + (eqSlider.horizontal ? (eqSlider.availableHeight - height) / 2 : eqSlider.visualPosition * (eqSlider.availableHeight - height))
                implicitWidth: sliderDelegate.s(16)
                implicitHeight: sliderDelegate.s(16)
                width: sliderDelegate.s(16); height: sliderDelegate.s(16)
                radius: sliderDelegate.s(8)

                property color handleColor: ThemeBackend.text || "#cdd6f4"
                property color handleHoverColor: Qt.lighter(eqAccent, 1.15)
                property color handleDragColor: Qt.lighter(eqAccent, 1.30)

                color: eqSlider.pressed ? handleDragColor : (eqSlider.hovered ? handleHoverColor : handleColor)
                Behavior on color { ColorAnimation { duration: 150 } }

                property real targetScale: eqSlider.pressed ? 1.25 : (eqSlider.hovered ? 1.08 : 1.0)
                Behavior on targetScale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                property real popScale: 1.0
                property real flashOpacity: 0.0

                SequentialAnimation {
                    id: eqHandlePopAnim
                    NumberAnimation { target: eqHandle; property: "popScale"; to: 1.12; duration: 100; easing.type: Easing.OutQuad }
                    NumberAnimation { target: eqHandle; property: "popScale"; to: 1.0; duration: 200; easing.type: Easing.OutCubic }
                }

                Connections {
                    target: eqSlider
                    function onMoved() { eqHandlePopAnim.restart(); }
                    function onPressedChanged() {
                        if (!eqSlider.pressed) {
                            eqHandle.flashOpacity = 0.35;
                            eqHandleFlashAnim.restart();
                        }
                    }
                }

                property var catColors: [
                    eqHandle.eqAccent,
                    ThemeBackend.pink || "#f5c2e7",
                    ThemeBackend.lavender || "#b4befe",
                    eqHandle.eqAccent,
                    ThemeBackend.blue || "#89b4fa"
                ]

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + sliderDelegate.s(31) * sliderDelegate.hitPulse
                    height: width
                    radius: width / 2
                    color: (parent.catColors && parent.catColors.length > 0) ? (parent.catColors[sliderDelegate.itemIndex % parent.catColors.length] || eqHandle.eqAccent) : eqHandle.eqAccent
                    opacity: sliderDelegate.hitPulse * (1.0 - eqHandle.lFade)
                    layer.enabled: true
                    layer.effect: MultiEffect { blurEnabled: true; blurMax: 32; blur: 1.0 }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: "#ffffff"
                    opacity: eqHandle.flashOpacity
                    PropertyAnimation on opacity { id: eqHandleFlashAnim; to: 0; duration: 300; easing.type: Easing.OutCubic }
                }

                scale: (targetScale * popScale) + (sliderDelegate.hitPulse * 0.4 * (1.0 - eqHandle.lFade))
            }
        }

        Text {
            Layout.column: 0
            Layout.row: sliderDelegate.isM3 ? 0 : 1
            text: sliderDelegate.bandLabel
            color: ThemeBackend.overlay1 || "#7f849c"
            font.family: ThemeBackend.fontFamily
            font.pixelSize: sliderDelegate.s(9.5)
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }
    }
}
