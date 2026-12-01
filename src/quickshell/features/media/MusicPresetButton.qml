import QtQuick
import QtQuick.Layouts
import "../../"
import "../../ui"

ClickButton {
    property var hostRoot: null
    property string name: ""
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: hostRoot ? hostRoot.s(28) : Scaler.s(28)
    cornerRadius: ThemeBackend.borderRadius
    buttonText: I18n.t("music.presets." + name.toLowerCase())
    textFontSize: hostRoot ? hostRoot.s(11.5) : Scaler.s(11.5)
    horizontalPadding: 0
    property bool isActivePreset: hostRoot && hostRoot.eqData && hostRoot.eqData.preset === name
    accentColor: isActivePreset ? (ThemeBackend.mauve || "#cba6f7") : (ThemeBackend.surface0 || "#313244")
    textColor: isActivePreset ? (ThemeBackend.base || "#1e1e2e") : (ThemeBackend.subtext0 || "#a6adc8")
    onClicked: { if (hostRoot) hostRoot.applyPresetOptimistically(name); }
}
