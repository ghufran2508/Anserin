import QtQuick
import "../../"

// Clean segmented pill control (2-4 options in one equal-width bar; 5+ options in a crisp multi-column grid).
Column {
    id: root
    property string label: ""
    property var options: []               // [{ id, name }]
    property string current: ""
    property int columns: 0                // 0 = auto (options.length if <= 4, else 4)
    property bool enabledRow: true
    signal chosen(string id)

    function s(v) { return Scaler.s(v); }

    width: parent ? parent.width : s(312)
    spacing: s(6)
    enabled: enabledRow
    opacity: enabledRow ? 1 : 0.42
    Behavior on opacity { NumberAnimation { duration: 150 } }

    readonly property int cols: columns > 0 ? columns : (options.length <= 4 ? Math.max(1, options.length) : 4)

    Text {
        visible: root.label !== ""
        text: root.label
        font.family: ThemeBackend.fontFamily
        font.pixelSize: Math.round(root.s(11.5))
        font.weight: Font.Medium
        color: Qt.alpha(ThemeBackend.text, 0.84)
    }

    Rectangle {
        width: parent.width
        implicitHeight: grid.implicitHeight + root.s(6)
        height: implicitHeight
        radius: root.s(12)
        color: Qt.alpha(ThemeBackend.crust, 0.55)
        border.width: 1
        border.color: Qt.alpha(ThemeBackend.surface2, 0.28)

        Grid {
            id: grid
            x: root.s(3); y: root.s(3)
            width: parent.width - root.s(6)
            columns: root.cols
            columnSpacing: root.s(3)
            rowSpacing: root.s(3)

            Repeater {
                model: root.options
                Rectangle {
                    id: pill
                    required property var modelData
                    readonly property bool active: root.current === modelData.id
                    width: Math.floor((grid.width - (grid.columns - 1) * grid.columnSpacing) / grid.columns)
                    height: root.s(29)
                    radius: root.s(9)
                    color: active ? Qt.alpha(ThemeBackend.mauve, 0.24)
                         : ma.containsMouse ? Qt.alpha(ThemeBackend.surface1, 0.65) : "transparent"
                    border.width: active ? 1 : 0
                    border.color: Qt.alpha(ThemeBackend.mauve, 0.55)
                    Behavior on color { ColorAnimation { duration: 130 } }

                    Text {
                        anchors.centerIn: parent
                        width: parent.width - root.s(8)
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: pill.modelData.name
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: Math.round(root.s(11.5))
                        font.weight: pill.active ? Font.DemiBold : Font.Medium
                        color: pill.active ? ThemeBackend.text : ThemeBackend.subtext0
                    }

                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Sounds.playSfx("reusables/iconbutton/click.wav", 0.55);
                            root.chosen(pill.modelData.id);
                        }
                    }
                }
            }
        }
    }
}
