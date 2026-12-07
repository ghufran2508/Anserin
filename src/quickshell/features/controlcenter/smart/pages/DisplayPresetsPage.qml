import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../../../../"
import "../../../guide/display"
import "../../../../ui"

// 3B. DISPLAY -> PRESETS (real PresetSaver, FilePicker, PresetCard grid)
Column {
    id: page
    property var app: null
    spacing: 11

    PresetSaver { id: saver }
    Item {
        width: 0; height: 0; visible: false
        FilePicker {
            id: importPicker
            rootObj: page.app ? page.app.shim : null
            onOpened: if (page.app) page.app.modalOpened()
            onClosed: if (page.app) page.app.modalClosed()
            titleText: "Import preset"
            nameFilters: ["*.json"]
            places: [
                { name: "Downloads", icon: "󰇚", path: "file://" + (Quickshell.env("XDG_DOWNLOAD_DIR") || (Quickshell.env("HOME") + "/Downloads")) },
                { name: "Home", icon: "󰋜", path: "file://" + Quickshell.env("HOME") }
            ]
            onFileSelected: function(filePath, fileName) { if (filePath) ConfigProfiles.importFile(filePath); }
        }
    }
    Component.onDestruction: importPicker.close()

    property string newPresetName: ""
    readonly property string nextPresetName: ConfigProfiles.nextName || ("config-" + (ConfigProfiles.styleProfiles.length + 1))
    readonly property string presetStatus: saver.captureError || ConfigProfiles.error || (saver.busy ? "Working…" : ConfigProfiles.message)

    SCard {
        app: page.app
        title: "Save preset"; icon: "󰆓"
        SField {
            app: page.app
            icon: "󰆓"; title: "Preset name"; text: page.newPresetName; placeholder: page.nextPresetName; actionText: "Save"
            onEdited: (v) => page.newPresetName = v
            onSubmitted: (v) => {
                if (!saver.busy) saver.savePreset((v || "").trim());
                page.newPresetName = "";
                page.app.sfx.playQuick();
            }
        }
        SAction { app: page.app; width: parent.width; icon: "󰋺"; title: "Import preset (.json)"; actionText: "Import"; onTriggered: { page.app.sfx.playClick(); importPicker.openWithOptionalPath(""); } }
        Text { visible: page.presetStatus !== ""; width: parent.width; leftPadding: 4; wrapMode: Text.WordWrap
               text: page.presetStatus; font.family: page.app.uiFont; font.pixelSize: page.app.fz(10); color: page.app.cSub }
    }

    SCard {
        app: page.app
        title: "Presets"; icon: "󰆓"; statusText: ConfigProfiles.styleProfiles.length + " SAVED"
        GridLayout {
            id: presetGrid
            width: parent.width
            columns: 2; columnSpacing: 8; rowSpacing: 8
            Repeater {
                model: ConfigProfiles.styleProfiles
                PresetCard {
                    required property var modelData
                    profile: modelData.profile
                    profileIndex: modelData.index
                    rootObj: page.app.shim
                    enabled: !saver.busy
                    Layout.fillWidth: true
                    Layout.preferredWidth: (presetGrid.width - presetGrid.columnSpacing) / 2
                    Layout.maximumWidth: Layout.preferredWidth
                }
            }
        }
        Text {
            visible: ConfigProfiles.ready && ConfigProfiles.styleProfiles.length === 0
            width: parent.width; leftPadding: 4; wrapMode: Text.WordWrap
            text: "No presets yet. Save the current layout to get started."
            font.family: page.app.uiFont; font.pixelSize: page.app.fz(11); color: page.app.cSub
        }
    }
}
