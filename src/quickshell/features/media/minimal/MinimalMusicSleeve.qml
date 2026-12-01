import QtQuick
import QtQuick.Effects
import "../../../"
import "../../../ui/expressive"

// Minimal Music's album sleeve (160 x 160, breathes with the bass) with a spinning vinyl that slides out from
// behind it while playing. Clicking the sleeve plays / pauses.
Item {
    id: sleeve
    property var st: null
    readonly property bool playing: st ? st.playing : false

    // Smooth bass bounce for cover sleeve (subtle, tactile, never jittery)
    ExSpring {
        id: bassBounce
        token: "spatialFast"
        eps: 0.002
        target: sleeve.playing && sleeve.st ? Math.min(0.028, sleeve.st.bassEnergy * 0.032) : 0.0
    }
    // Vinyl slides out smoothly from behind album sleeve while playing
    ExSpring {
        id: vinylSlide
        token: "spatialDefault"
        eps: 0.05
        target: sleeve.playing ? 32 : 0
    }

    // Sliding spinning vinyl disc tucked behind the sleeve
    Item {
        id: vinylDisc
        width: 148
        height: 148
        x: 12 + vinylSlide.value
        y: (parent.height - height) * 0.5
        opacity: Math.max(0.0, Math.min(1.0, vinylSlide.value / 14.0))
        visible: opacity > 0.01

        Item {
            anchors.fill: parent
            RotationAnimation on rotation {
                from: 0; to: 360; duration: 9500
                loops: Animation.Infinite
                running: sleeve.visible && sleeve.playing && (sleeve.st ? sleeve.st.active : false)
            }
            Rectangle {
                anchors.fill: parent
                radius: width * 0.5
                color: "#0e1217"
                border.width: 1.5
                border.color: Qt.rgba(1, 1, 1, 0.16)
            }
            // Concentric vinyl micro-grooves
            Repeater {
                model: [130, 112, 94, 76]
                Rectangle {
                    required property int modelData
                    anchors.centerIn: parent
                    width: modelData; height: modelData; radius: modelData * 0.5
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.08)
                }
            }
            // Diagonal specular sheen rotating subtly with record
            Rectangle {
                anchors.centerIn: parent
                width: 138; height: 22; radius: 11
                rotation: -35
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.0) }
                    GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.11) }
                    GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                }
            }
            // Center accent label + spindle hole
            Rectangle {
                anchors.centerIn: parent
                width: 44; height: 44; radius: 22
                color: sleeve.st ? sleeve.st.cAccent : ThemeBackend.mauve
                Rectangle {
                    anchors.centerIn: parent
                    width: 10; height: 10; radius: 5
                    color: "#0e1217"
                }
            }
        }
    }

    // Album Sleeve (160 x 160) with subtle bass breath & glass rim
    Item {
        id: coverBox
        x: 0
        y: (parent.height - height) * 0.5
        width: 160
        height: 160
        scale: (coverMa.pressed ? 0.96 : 1.0) + bassBounce.value
        Behavior on scale { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }

        // Soft ambient accent drop glow
        Rectangle {
            anchors.centerIn: parent
            width: parent.width + 12
            height: parent.height + 12
            radius: 26
            color: sleeve.st ? Qt.rgba(sleeve.st.cAccent.r, sleeve.st.cAccent.g, sleeve.st.cAccent.b, sleeve.playing ? 0.24 : 0.10) : "transparent"
            Behavior on color { ColorAnimation { duration: 350 } }
        }

        Rectangle {
            id: coverMask
            anchors.fill: parent
            radius: 22
            visible: false
            layer.enabled: true
        }

        Rectangle {
            anchors.fill: parent
            radius: 22
            color: sleeve.st ? sleeve.st.cSurface1 : ThemeBackend.surface1

            Image {
                id: coverImg
                anchors.fill: parent
                source: sleeve.st ? sleeve.st.coverUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                retainWhileLoading: true
                smooth: true
                visible: false
            }
            MultiEffect {
                anchors.fill: parent
                source: coverImg
                maskEnabled: true
                maskSource: coverMask
                visible: coverImg.status === Image.Ready
            }

            // Calm empty-state emblem when no cover is loaded
            Item {
                anchors.fill: parent
                visible: coverImg.status !== Image.Ready
                ExShape {
                    anchors.centerIn: parent
                    width: 72; height: 72
                    shape: sleeve.playing ? "flower" : "cookie"
                    lobes: 8
                    color: sleeve.st ? sleeve.st.cAccentSoft : ThemeBackend.surface2
                }
                Text {
                    anchors.centerIn: parent
                    text: "󰎈"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: 30
                    color: sleeve.st ? sleeve.st.cAccent : ThemeBackend.mauve
                }
            }

            // Tactile glass rim border
            Rectangle {
                anchors.fill: parent
                radius: 22
                color: "transparent"
                border.width: 1
                border.color: sleeve.st && sleeve.st.isLight ? Qt.rgba(0, 0, 0, 0.10) : Qt.rgba(1, 1, 1, 0.18)
            }
        }

        MouseArea {
            id: coverMa
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: if (sleeve.st) sleeve.st.togglePlay()
        }
    }
}
