import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../../../"
import "../../../ui"
import "../../../ui/guide"
import "../../wallpaper" as WallpaperUi
import "."

Item {
    id: themeTabRoot
    required property var rootObj
    required property int tabIndex
    property int subTabIndex: 0

    anchors.fill: parent
    visible: rootObj.currentTab === tabIndex && rootObj.currentSubTab === subTabIndex
    opacity: visible ? 1.0 : 0.0
    property real slideY: visible ? 0 : rootObj.s(10)

    Behavior on slideY { NumberAnimation { duration: 250; easing.type: Easing.OutQuart } }
    transform: Translate { y: themeTabRoot.slideY }
    Behavior on opacity { NumberAnimation { duration: 250 } }

    // the page's logic lives in ThemeLogic.qml (shared with the Control Center's board); the names below keep
    // the page reading it as before
    ThemeLogic {
        id: logic
        rootObj: themeTabRoot.rootObj
        onFontInstalled: fontPickerPopup.close()
    }
    property alias themeSettings: logic.themeSettings
    property alias currentFontFamily: logic.currentFontFamily
    property alias currentBorderRadius: logic.currentBorderRadius
    property alias currentPreset: logic.currentPreset
    property alias currentWallpaperDir: logic.currentWallpaperDir
    property alias availableWallpaperDirs: logic.availableWallpaperDirs
    property alias availableFonts: logic.availableFonts
    property alias themeSearchText: logic.themeSearchText
    property alias filteredUserPresets: logic.filteredUserPresets
    property alias filteredSystemPresets: logic.filteredSystemPresets
    property alias currentWallpaperPath: logic.currentWallpaperPath
    property alias wallpaperRevision: logic.wallpaperRevision
    readonly property alias orbitWallpaperPath: logic.orbitWallpaperPath
    property alias isWallpaperVideo: logic.isWallpaperVideo
    function loadAvailableFonts() { return logic.loadAvailableFonts(); }
    function getSnappedRadius(rawVal) { return logic.getSnappedRadius(rawVal); }
    function activateTab() { return logic.activateTab(); }
    function getCardBase(m) { return logic.getCardBase(m); }
    function getCardText(m) { return logic.getCardText(m); }
    function getCardDots(m) { return logic.getCardDots(m); }
    function saveCustomTheme(themeObj) { return logic.saveCustomTheme(themeObj); }
    function deleteCustomTheme(themeName) { return logic.deleteCustomTheme(themeName); }
    function updateWallpaperDirSetting() { return logic.updateWallpaperDirSetting(); }
    function updateFontSetting() { return logic.updateFontSetting(); }
    function updateBorderRadiusSetting() { return logic.updateBorderRadiusSetting(); }
    function applyPreset(modelData) { return logic.applyPreset(modelData); }
    function installFont(filePath, fileName) { return logic.installFont(filePath, fileName); }

    readonly property bool orbit: themeSettings.generalLayout === "orbit" || rootObj.orbitRequested === true
    readonly property string orbitConnectionStyle: themeSettings.orbitConnectionStyle === "wifi" ? "wifi" : "link"
    readonly property string orbitImageStyle: ["rectangle", "circle", "bordered"].indexOf(themeSettings.orbitImageStyle) >= 0 ? themeSettings.orbitImageStyle : "rectangle"
    readonly property color orbitActiveColor: Qt.lighter(ThemeBackend.sapphire, 1.15)
    readonly property color orbitBorderColor: themeSettings.orbitBorderColor === "white" ? "#ffffff" : orbitActiveColor
    property int orbitTool: -1
    property bool wallpaperApplyPending: false
    readonly property bool orbitOverview: orbit && orbitTool < 0
    property real orbitPageOpacity: 1
    property real orbitPageSlide: 0
    function playOrbitPageEnter() {
        if (orbit && visible && orbitPageEnter) orbitPageEnter.restart();
    }
    ParallelAnimation {
        id: orbitPageEnter
        objectName: "theme-orbit-page-enter"
        NumberAnimation { target: themeTabRoot; property: "orbitPageOpacity"; from: 0; to: 1; duration: 250 }
        NumberAnimation { target: themeTabRoot; property: "orbitPageSlide"; from: rootObj.s(10); to: 0; duration: 250; easing.type: Easing.OutQuart }
    }
    onOrbitChanged: {
        orbitTool = -1;
        if (themeFlick) themeFlick.contentY = 0;
        if (orbit) playOrbitPageEnter();
        else if (orbitPageEnter) orbitPageEnter.stop();
    }
    onOrbitToolChanged: {
        if (themeFlick) themeFlick.contentY = 0;
        if (fontDropdown && fontDropdown.isOpen) fontDropdown.closePopup();
        if (wpDirDropdown && wpDirDropdown.isOpen) wpDirDropdown.closePopup();
        playOrbitPageEnter();
    }
    function revealOrbitSetting() {
        let tools = {wallpaper: 0, wallpaper_preview: 0, wallpaper_dir: 1, font: 1, border_radius: 1, colors: 1};
        let tool = tools[themeTabRoot.rootObj.highlightedSettingId];
        if (orbit && tool !== undefined) orbitTool = tool;
    }
    Connections {
        target: themeTabRoot.rootObj
        function onHighlightedSettingIdChanged() { themeTabRoot.revealOrbitSetting(); }
    }









    property real gridAvailableWidth: Math.max(0, settingsCol.width - rootObj.s(24))
    property real tileWidth: Math.max(rootObj.s(80), (gridAvailableWidth - 2 * rootObj.s(10)) / 3)










    onVisibleChanged: {
        if (visible) {
            if (orbit) {
                orbitTool = -1;
                if (themeFlick) themeFlick.contentY = 0;
                revealOrbitSetting();
            }
            playOrbitPageEnter();
            activateTab();
        } else {
            orbitPageEnter.stop();
            logic.activateDebounceTimer.stop();
            if (fontDropdown.isOpen) fontDropdown.closePopup();
            if (wpDirDropdown.isOpen) wpDirDropdown.closePopup();
            themeEditorPopup.close();
        }
    }







    Component.onCompleted: {
        if (rootObj.isGuidePopup === true) rootObj.themeGeneralPage = themeTabRoot;
        themeTabRoot.loadAvailableFonts();
        if (visible) {
            playOrbitPageEnter();
            activateTab();
        }
    }

    Component.onDestruction: {
        if (rootObj && rootObj.themeGeneralPage === themeTabRoot) rootObj.themeGeneralPage = null;
    }








    ThemeEditor {
        id: themeEditorPopup
        objectName: "theme-preset-editor"
        rootObj: themeTabRoot.rootObj
        tileWidth: themeTabRoot.tileWidth
        onSaveRequested: function(themeObj) {
            themeTabRoot.saveCustomTheme(themeObj);
            themeTabRoot.applyPreset(themeObj);
        }
    }






    FontPicker {
        id: fontPickerPopup
        objectName: "theme-font-picker"
        rootObj: themeTabRoot.rootObj
        onFontSelected: function(filePath, fileName) {
            if (filePath && filePath.trim() !== "" && fileName && fileName.trim() !== "") {
                themeTabRoot.installFont(filePath, fileName);
            }
        }
    }

    Flickable {
        id: themeFlick
        objectName: "theme-general-scroll"
        anchors.fill: parent
        anchors.topMargin: rootObj.s(4)
        anchors.leftMargin: rootObj.s(8)
        anchors.rightMargin: rootObj.s(8)
        anchors.bottomMargin: rootObj.s(4)
        contentHeight: settingsCol.implicitHeight
        contentWidth: width
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: settingsCol
            objectName: "theme-orbit-page-content"
            opacity: themeTabRoot.orbit ? themeTabRoot.orbitPageOpacity : 1
            transform: Translate { y: themeTabRoot.orbit ? themeTabRoot.orbitPageSlide : 0 }
            x: rootObj.s(6)
            width: parent.width - rootObj.s(12)
            spacing: rootObj.s(6)

            RowLayout {
                objectName: "theme-orbit-tool-header"
                visible: themeTabRoot.orbit && !themeTabRoot.orbitOverview
                Layout.fillWidth: true
                Layout.bottomMargin: rootObj.s(12)
                spacing: rootObj.s(12)
                ClickButton {
                    objectName: "theme-orbit-back"
                    buttonText: "Back"
                    buttonIcon: "󰁍"
                    textFontSize: rootObj.s(12)
                    cornerRadius: ThemeBackend.clampedBorderRadius
                    accentColor: ThemeBackend.surface0
                    textColor: ThemeBackend.text
                    onClicked: themeTabRoot.orbitTool = -1
                }
                Text {
                    Layout.fillWidth: true
                    // General opens without a heading; Wallpaper keeps its own
                    text: ["Wallpaper", ""][themeTabRoot.orbitTool] || ""
                    color: ThemeBackend.text
                    font { family: ThemeBackend.fontFamily; pixelSize: rootObj.s(16); bold: true }
                }
            }
            ThemeOrbitHub {
                id: wpPreviewContainer
                tabRoot: themeTabRoot
                rootObj: themeTabRoot.rootObj
                wallpaperDirRowItem: wallpaperDirRow
                flickItem: themeFlick
                // the theme picture only belongs to the Orbit overview; the Original layout has none
                visible: themeTabRoot.orbit && themeTabRoot.orbitOverview
                Layout.alignment: Qt.AlignHCenter
                Layout.fillWidth: true
                Layout.preferredHeight: themeTabRoot.orbit ? Math.max(rootObj.s(340), themeFlick.height - rootObj.s(10)) : rootObj.s(220)
                Layout.topMargin: rootObj.s(6)
                Layout.bottomMargin: rootObj.s(4)
            }
            SettingsRow {
                id: wallpaperDirRow
                rootObj: themeTabRoot.rootObj
                settingId: "wallpaper_dir"
                objectName: "theme-wallpaper_dir-row"
                visible: !themeTabRoot.orbit || themeTabRoot.orbitTool === 1
                icon: "󰸉"
                title: I18n.t("guide.theme.wallpaper.title") || "Wallpaper Directory"
                description: I18n.t("guide.theme.wallpaper.desc") || "Directory to search for wallpapers"
                searchKeywords: "wallpaper directory folder path pictures wallpapers"

                IconButton {
                    Layout.preferredWidth: rootObj.s(32)
                    Layout.preferredHeight: rootObj.s(32)
                    Layout.alignment: Qt.AlignVCenter
                    cornerRadius: rootObj.s(6)
                    buttonIcon: "󰉋"
                    iconOffsetX: -2
                    iconFontSize: rootObj.s(14)
                    accentColor: ThemeBackend.surface0
                    textColor: isHoveredOrHighlighted ? ThemeBackend.text : ThemeBackend.overlay2
                    onClicked: {
                        if (themeTabRoot.currentWallpaperDir && themeTabRoot.currentWallpaperDir !== "") {
                            let escapeBash = function(str) { return String(str).replace(/(["\\$`])/g, '\\$1'); };
                            FileManager.openFolder(themeTabRoot.currentWallpaperDir, true);
                        }
                    }
                }

                Dropdown {
                    id: wpDirDropdown
                    objectName: "theme-wallpaper-directory"
                    Layout.preferredWidth: rootObj.s(260)
                    Layout.preferredHeight: rootObj.s(32)
                    Layout.alignment: Qt.AlignVCenter
                    options: themeTabRoot.availableWallpaperDirs
                    isPathSelector: true
                    fuzzySearch: true
                    currentIndex: options.indexOf(themeTabRoot.currentWallpaperDir) >= 0 ? options.indexOf(themeTabRoot.currentWallpaperDir) : 0
                    placeholderText: I18n.t("guide.theme.wallpaper.select_dir") || "Select directory..."
                    fontFamily: ThemeBackend.fontFamily
                    accentColor: ThemeBackend.mauve
                    baseColor: ThemeBackend.surface0
                    hoverColor: ThemeBackend.surface1
                    dropdownColor: ThemeBackend.surface0
                    borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
                    textColor: ThemeBackend.text
                    activeTextColor: ThemeBackend.crust
                    cornerRadius: ThemeBackend.borderRadius
                    fontPixelSize: rootObj.s(11)
                    onValueChanged: function(index, value) {
                        themeTabRoot.currentWallpaperDir = value;
                        themeTabRoot.updateWallpaperDirSetting();
                    }
                    onSelected: function(index, value) {
                        themeTabRoot.currentWallpaperDir = value;
                        themeTabRoot.updateWallpaperDirSetting();
                    }
                    onClicked: {
                        logic.wallpaperDirScanner.running = false;
                        logic.wallpaperDirScanner.running = true;
                    }
                }
            }

            Loader {
                id: orbitWallpaperLoader
                objectName: "theme-orbit-wallpaper-browser"
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(rootObj.s(240), themeFlick.height - rootObj.s(72))
                visible: themeTabRoot.orbit && themeTabRoot.visible && themeTabRoot.orbitTool === 0
                active: visible || themeTabRoot.wallpaperApplyPending
                onLoaded: themeTabRoot.wallpaperApplyPending = item.mediaApplyPending
                sourceComponent: WallpaperUi.WallpaperPicker {
                    anchors.fill: parent
                    embedded: true
                    visible: themeTabRoot.orbit && themeTabRoot.visible && themeTabRoot.orbitTool === 0
                }
            }
            Connections {
                id: wallpaperApplyLink
                target: orbitWallpaperLoader.item
                ignoreUnknownSignals: true
                function onMediaApplyPendingChanged() { themeTabRoot.wallpaperApplyPending = target.mediaApplyPending; }
            }

            SettingsRow {
                rootObj: themeTabRoot.rootObj
                settingId: "font"
                objectName: "theme-font-row"
                visible: !themeTabRoot.orbit || themeTabRoot.orbitTool === 1
                icon: "󰛖"
                title: I18n.t("guide.theme.font.title")
                description: I18n.t("guide.theme.font.desc")
                searchKeywords: "font typeface family typography text"

                IconButton {
                    Layout.preferredWidth: rootObj.s(32)
                    Layout.preferredHeight: rootObj.s(32)
                    Layout.alignment: Qt.AlignVCenter
                    cornerRadius: rootObj.s(6)
                    buttonIcon: "󰉋"
                    iconOffsetX: -2
                    iconFontSize: rootObj.s(14)
                    accentColor: ThemeBackend.surface0
                    textColor: isHoveredOrHighlighted ? ThemeBackend.text : ThemeBackend.overlay2
                    onClicked: {
                        let userFontsPath = Caching.stateDir ? (Caching.stateDir + "/fonts") : (Caching.home + "/.local/state/anserin/fonts");
                        let escapeBash = function(str) { return String(str).replace(/(["\\$`])/g, '\\$1'); };
                        FileManager.openFolder(userFontsPath, true);
                    }
                }

                IconButton {
                    Layout.preferredWidth: rootObj.s(32)
                    Layout.preferredHeight: rootObj.s(32)
                    Layout.alignment: Qt.AlignVCenter
                    cornerRadius: rootObj.s(6)
                    buttonIcon: "󰐕"
                    iconFontSize: rootObj.s(14)
                    accentColor: ThemeBackend.surface0
                    textColor: isHoveredOrHighlighted ? ThemeBackend.text : ThemeBackend.overlay2
                    objectName: "theme-font-import"
                    onClicked: fontPickerPopup.openPicker()
                }

                Dropdown {
                    id: fontDropdown
                    objectName: "theme-font-selector"
                    Layout.preferredWidth: rootObj.s(220)
                    Layout.preferredHeight: rootObj.s(32)
                    Layout.alignment: Qt.AlignVCenter
                    options: themeTabRoot.availableFonts
                    currentIndex: options.indexOf(themeTabRoot.currentFontFamily) >= 0 ? options.indexOf(themeTabRoot.currentFontFamily) : 0
                    placeholderText: I18n.t("guide.theme.font.select")
                    fontFamily: ThemeBackend.fontFamily
                    useOptionAsFontFamily: true
                    accentColor: ThemeBackend.mauve
                    baseColor: ThemeBackend.surface0
                    hoverColor: ThemeBackend.surface1
                    dropdownColor: ThemeBackend.surface0
                    borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
                    textColor: ThemeBackend.text
                    activeTextColor: ThemeBackend.crust
                    cornerRadius: ThemeBackend.borderRadius
                    fontPixelSize: rootObj.s(11)
                    onValueChanged: function(index, value) {
                        themeTabRoot.currentFontFamily = value;
                        themeTabRoot.updateFontSetting();
                    }
                    onClicked: {
                        themeTabRoot.loadAvailableFonts();
                    }
                }
            }

            SettingsRow {
                rootObj: themeTabRoot.rootObj
                settingId: "border_radius"
                objectName: "theme-border_radius-row"
                visible: !themeTabRoot.orbit || themeTabRoot.orbitTool === 1
                icon: "󰞁"
                title: I18n.t("guide.theme.radius.title")
                description: I18n.t("guide.theme.radius.desc")
                searchKeywords: "border radius corner round curvature rounding px"

                NumberSelector {
                    id: radiusSelector
                    objectName: "theme-radius-selector"
                    implicitWidth: rootObj.s(150)
                    implicitHeight: rootObj.s(32)
                    from: 0
                    to: 64
                    stepSize: 1
                    decimals: 0
                    suffix: "px"
                    value: themeTabRoot.currentBorderRadius
                    baseColor: ThemeBackend.surface0
                    accentColor: ThemeBackend.mauve
                    buttonColor: ThemeBackend.surface1
                    buttonTextColor: ThemeBackend.text
                    textColor: ThemeBackend.text
                    subTextColor: ThemeBackend.subtext0
                    borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
                    cornerRadius: ThemeBackend.borderRadius
                    fontFamily: ThemeBackend.fontFamily
                    fontPixelSize: rootObj.s(11)
                    onValueChanged: function(val) {
                        let num = (typeof val === "number" && !isNaN(val)) ? val : value;
                        let rounded = Math.round(num);
                        let snapped = themeTabRoot.getSnappedRadius(rounded);
                        if (!isNaN(snapped) && snapped >= 0 && snapped <= 64 && themeTabRoot.currentBorderRadius !== snapped) {
                            themeTabRoot.currentBorderRadius = snapped;
                            logic.borderRadiusDebounceTimer.restart();
                        }
                    }
                    onTriggered: {
                        let rounded = Math.round(radiusSelector.value);
                        let snapped = themeTabRoot.getSnappedRadius(rounded);
                        themeTabRoot.currentBorderRadius = snapped;
                        themeTabRoot.updateBorderRadiusSetting();
                    }
                }
            }

            GeneralExtras {
                rootObj: themeTabRoot.rootObj
                visible: !themeTabRoot.orbit || themeTabRoot.orbitTool === 1
            }

            Rectangle {
                objectName: "theme-colors-section"
                visible: !themeTabRoot.orbit || themeTabRoot.orbitTool === 1
                Layout.fillWidth: true
                implicitHeight: themesSectionCol.implicitHeight + rootObj.s(12)
                radius: ThemeBackend.borderRadius
                color: Qt.alpha(ThemeBackend.surface0, 0.4)
                border.width: 0
                clip: true

                ColumnLayout {
                    id: themesSectionCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    spacing: 0

                    SettingsRow {
                        id: colorSchemesRow
                        rootObj: themeTabRoot.rootObj
                        settingId: "colors"
                        icon: "󰏘"
                        title: I18n.t("guide.theme.colors.title")
                        description: I18n.t("guide.theme.colors.desc")
                        searchKeywords: "colors theme presets scheme palette matugen catppuccin"
                        baseColor: "transparent"
                        hoverColor: "transparent"
                        borderWidth: 0
                        color: highlightFlash > 0.001 ? Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, highlightFlash * 0.18) : "transparent"

                        IconButton {
                            Layout.alignment: Qt.AlignVCenter
                            size: rootObj.s(32)
                            Layout.preferredWidth: rootObj.s(32)
                            Layout.preferredHeight: rootObj.s(32)
                            cornerRadius: rootObj.s(8)
                            buttonIcon: "󰐕"
                            iconFontSize: rootObj.s(14)
                            accentColor: ThemeBackend.surface0
                            textColor: isHoveredOrHighlighted ? ThemeBackend.text : ThemeBackend.overlay2
                            objectName: "theme-preset-new"
                            onClicked: {
                                if (typeof Sounds !== "undefined") Sounds.playSfx("reusables/clickbutton/click.wav");
                                themeEditorPopup.openForNew();
                            }
                        }

                        Input {
                            id: themeSearchInput
                            objectName: "theme-preset-search"
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: rootObj.s(180)
                            placeholderText: I18n.t("guide.theme.colors.search")
                            baseColor: ThemeBackend.surface0
                            accentColor: ThemeBackend.mauve
                            textColor: ThemeBackend.text
                            subTextColor: ThemeBackend.subtext0
                            borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
                            cornerRadius: ThemeBackend.borderRadius
                            fontPixelSize: rootObj.s(11)
                            charSpacing: 1
                            onTextEdited: newText => themeTabRoot.themeSearchText = newText
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Qt.alpha(ThemeBackend.surface1, 0.3)
                    }

                    ThemePresetGrid {
                        id: themesGrid
                        page: themeTabRoot
                        rootObj: themeTabRoot.rootObj
                        Layout.fillWidth: true
                        Layout.leftMargin: rootObj.s(12)
                        Layout.rightMargin: rootObj.s(12)
                        Layout.topMargin: rootObj.s(12)
                        Layout.bottomMargin: rootObj.s(12)
                    }
                }
            }
        }
    }
}
