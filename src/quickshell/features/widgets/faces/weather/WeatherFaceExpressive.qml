import QtQuick
import QtQuick.Layouts
import "../../../../ui"
import "../../../../"

// Expressive Weather Mini Desktop Widget (variant "expressive" under "weather")
Item {
    id: root
    anchors.fill: parent
    clip: true

    property real minWidth: 180
    property real minHeight: 96
    property real maxWidth: 560
    property real maxHeight: 300
    property real minAspect: 1.2
    property real maxAspect: 3.2
    property bool isRound: false

    readonly property bool isLight: ThemeBackend.isLightTheme
    function readableTint(c) {
        if (!c) return "#f9e2af";
        const lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
        if (!isLight && lum < 0.34) return Qt.lighter(c, 1.55);
        if (isLight && lum > 0.68) return Qt.darker(c, 1.45);
        return c;
    }
    readonly property var wData: Weather.data
    readonly property var today: (wData && wData.forecast && wData.forecast.length > 0) ? wData.forecast[0] : null
    readonly property string tempText: (wData && wData.current_temp !== undefined) ? (Math.round(Number(wData.current_temp)) + (Weather.unitSym || "°C")) : "--°"
    readonly property string iconGlyph: (wData && wData.current_icon) ? wData.current_icon : "󰖙"
    readonly property string condText: (today && today.desc) ? today.desc : "Weather"
    readonly property string feelsText: (today && today.feels_like !== undefined) ? ("Feels " + Math.round(Number(today.feels_like)) + "°") : ""
    readonly property string extraText: today ? ("Hum " + Math.round(Number(today.humidity || 0)) + "% · Wind " + Number(today.wind || 0).toFixed(0) + (Weather.unit === "imperial" ? " mph" : " m/s")) : ""

    Rectangle {
        anchors.fill: parent
        radius: Math.min(26, Math.max(14, ThemeBackend.clampedBorderRadius + 6))
        color: glassBg.active ? "transparent" : Qt.rgba(ThemeBackend.surface0.r, ThemeBackend.surface0.g, ThemeBackend.surface0.b, root.isLight ? 0.90 : 0.84)
        border.width: 1
        border.color: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.52)
        clip: true

        WallpaperBlur {
            id: glassBg
            z: -1
            anchors.fill: parent
            radius: parent.radius
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.max(10, Math.round(Math.min(root.width, root.height) * 0.11))
            spacing: 12

            Text {
                text: root.iconGlyph
                font.family: ThemeBackend.iconFont
                font.pixelSize: Math.max(26, Math.min(54, Math.round(root.height * 0.34)))
                color: root.readableTint(ThemeBackend.yellow)
                Layout.alignment: Qt.AlignVCenter
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                Text {
                    text: root.tempText
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: Math.max(18, Math.min(40, Math.round(root.height * 0.24)))
                    font.weight: Font.Bold
                    color: ThemeBackend.text
                }
                Text {
                    text: root.condText + (root.feelsText ? (" · " + root.feelsText) : "")
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: Math.max(10, Math.min(14, Math.round(root.height * 0.095)))
                    color: ThemeBackend.subtext0
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    visible: root.extraText !== ""
                    text: root.extraText
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: Math.max(9, Math.min(13, Math.round(root.height * 0.085)))
                    font.weight: Font.Medium
                    color: ThemeBackend.mauve
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }
    }
}
