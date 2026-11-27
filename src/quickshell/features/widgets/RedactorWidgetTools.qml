import QtQuick
import QtQuick.Layouts
import "../../"
import "../../ui"
import "."

ColumnLayout {
    id: bottomChrome
    property var widgetProxyItem: null
    property var itemModel: null
    property var mode: null
    property var previewLoader: null

    function s(v) { return Scaler.s(v); }

    parent: mode ? mode.topToolsHost : null
    x: parent ? (parent.width - implicitWidth) / 2 : 0
    y: parent ? (parent.height - implicitHeight) / 2 : 0
    z: 40
    opacity: (widgetProxyItem && widgetProxyItem.isSelected) ? 1.0 : 0.0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 150 } }
    spacing: s(6)

    Component {
        id: defaultAdditionalButtonComponent
        IconButton {
            id: defBtn
            property var settingData: null
            size: bottomChrome.s(34)
            cornerRadius: ThemeBackend.borderRadius
            buttonIcon: (defBtn.settingData && defBtn.settingData.icon) ? defBtn.settingData.icon : ""
            iconFontSize: bottomChrome.s((defBtn.settingData && defBtn.settingData.iconFontSize) ? defBtn.settingData.iconFontSize : 16)
            accentColor: bottomChrome.mode ? bottomChrome.mode.resolveThemeColor((defBtn.settingData && defBtn.settingData.accentColor) ? defBtn.settingData.accentColor : "surface0") : ThemeBackend.surface0
            textColor: bottomChrome.mode ? bottomChrome.mode.resolveThemeColor((defBtn.settingData && defBtn.settingData.textColor) ? defBtn.settingData.textColor : "mauve") : ThemeBackend.mauve
            onClicked: {
                if (defBtn.settingData && defBtn.settingData.action && bottomChrome.mode && bottomChrome.widgetProxyItem) {
                    bottomChrome.mode.handleAdditionalAction(defBtn.settingData.action, bottomChrome.widgetProxyItem.wIndex, bottomChrome.widgetProxyItem.wId, bottomChrome.widgetProxyItem);
                }
            }
        }
    }

    property var variantsList: widgetProxyItem ? WidgetRegistry.variantList(widgetProxyItem.wType) : []
    property bool hasVariants: variantsList.length > 1

    RowLayout {
        spacing: bottomChrome.s(4)
        Layout.alignment: Qt.AlignHCenter

        Rectangle {
            id: pxReadoutPill
            implicitWidth: pxReadoutText.implicitWidth + bottomChrome.s(16)
            implicitHeight: bottomChrome.s(34)
            color: Qt.rgba(ThemeBackend.base.r, ThemeBackend.base.g, ThemeBackend.base.b, 0.95)
            border.width: 1.2
            border.color: Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.48)
            radius: height / 2

            Text {
                id: pxReadoutText
                anchors.centerIn: parent
                text: bottomChrome.itemModel ? (Math.round(bottomChrome.itemModel.wWidth) + "×" + Math.round(bottomChrome.itemModel.wHeight)) : ""
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Math.round(bottomChrome.s(11.5))
                font.bold: true
                color: ThemeBackend.text
            }
        }

        Rectangle {
            id: arReadoutPill
            implicitWidth: arReadoutText.implicitWidth + bottomChrome.s(16)
            implicitHeight: bottomChrome.s(34)
            color: Qt.rgba(ThemeBackend.base.r, ThemeBackend.base.g, ThemeBackend.base.b, 0.95)
            border.width: 1.2
            border.color: Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.48)
            radius: height / 2

            Text {
                id: arReadoutText
                anchors.centerIn: parent
                text: (bottomChrome.itemModel && bottomChrome.itemModel.wHeight > 0) ? ((bottomChrome.itemModel.wWidth / bottomChrome.itemModel.wHeight).toFixed(2) + ":1") : ""
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Math.round(bottomChrome.s(11.5))
                font.bold: true
                color: ThemeBackend.text
            }
        }

        Rectangle {
            id: pctReadoutPill
            implicitWidth: pctReadoutText.implicitWidth + bottomChrome.s(16)
            implicitHeight: bottomChrome.s(34)
            color: Qt.rgba(ThemeBackend.base.r, ThemeBackend.base.g, ThemeBackend.base.b, 0.95)
            border.width: 1.2
            border.color: Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.48)
            radius: height / 2

            Text {
                id: pctReadoutText
                anchors.centerIn: parent
                text: {
                    if (!bottomChrome.widgetProxyItem || !bottomChrome.itemModel) return "";
                    let def = bottomChrome.widgetProxyItem.getDefaultSize(bottomChrome.previewLoader ? bottomChrome.previewLoader.item : null);
                    return Math.round((bottomChrome.itemModel.wWidth / def.w) * 100) + "%";
                }
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Math.round(bottomChrome.s(11.5))
                font.bold: true
                color: ThemeBackend.mauve
            }
        }

        Repeater {
            model: bottomChrome.widgetProxyItem ? WidgetRegistry.additionalSettings(bottomChrome.widgetProxyItem.wType, "top", bottomChrome.widgetProxyItem.wVariant) : []
            delegate: Loader {
                id: settingLoaderTop
                Layout.alignment: Qt.AlignVCenter

                readonly property var currentSetting: modelData
                readonly property var currentProxy: bottomChrome.widgetProxyItem
                readonly property var currentModel: (bottomChrome.mode && bottomChrome.mode.activeWidgetsModel && currentProxy && currentProxy.wIndex >= 0 && currentProxy.wIndex < bottomChrome.mode.activeWidgetsModel.count) ? bottomChrome.mode.activeWidgetsModel.get(currentProxy.wIndex) : null
                readonly property var currentFace: bottomChrome.previewLoader ? bottomChrome.previewLoader.item : null

                sourceComponent: {
                    if (modelData.component) return modelData.component;
                    if (modelData.sourceComponent) return modelData.sourceComponent;
                    if (modelData.source || modelData.file) return null;
                    return defaultAdditionalButtonComponent;
                }
                source: {
                    if (modelData.component || modelData.sourceComponent) return "";
                    if (modelData.source) return Qt.resolvedUrl(modelData.source);
                    if (modelData.file) return Qt.resolvedUrl(modelData.file);
                    return "";
                }

                function setupControl() {
                    if (!item || !currentProxy) return;
                    try { if (item.settingData !== undefined) item.settingData = currentSetting; } catch (e) {}
                    try { if (item.typeData !== undefined) item.typeData = WidgetRegistry.types[currentProxy.wType]; } catch (e) {}
                    try { if (item.redactor !== undefined) item.redactor = bottomChrome.mode; } catch (e) {}
                    try { if (item.proxy !== undefined) item.proxy = currentProxy; } catch (e) {}
                    try { if (item.widgetProxy !== undefined) item.widgetProxy = currentProxy; } catch (e) {}
                    try { if (item.widgetData !== undefined) item.widgetData = currentModel; } catch (e) {}
                    try { if (item.item !== undefined) item.item = currentFace; } catch (e) {}
                    try { if (item.widget !== undefined) item.widget = currentFace || currentProxy; } catch (e) {}
                    try { if (item.targetWidget !== undefined) item.targetWidget = currentFace || currentProxy; } catch (e) {}
                    try { if (item.activeWidgetsModel !== undefined) item.activeWidgetsModel = bottomChrome.mode ? bottomChrome.mode.activeWidgetsModel : null; } catch (e) {}
                }

                onLoaded: setupControl()

                Connections {
                    target: bottomChrome.previewLoader
                    function onItemChanged() { settingLoaderTop.setupControl(); }
                }

                Connections {
                    target: bottomChrome.widgetProxyItem
                    function onWIndexChanged() { settingLoaderTop.setupControl(); }
                    function onWVariantChanged() { settingLoaderTop.setupControl(); }
                }
            }
        }

        IconButton {
            id: rotateBtn
            size: bottomChrome.s(34)
            cornerRadius: ThemeBackend.borderRadius
            buttonIcon: "󰑖"
            iconFontSize: bottomChrome.s(16)
            accentColor: ThemeBackend.surface0
            textColor: ThemeBackend.text
            onClicked: { if (bottomChrome.widgetProxyItem) bottomChrome.widgetProxyItem.rotateWidget(); }
        }

        IconButton {
            id: resetBtn
            size: bottomChrome.s(34)
            cornerRadius: ThemeBackend.borderRadius
            buttonIcon: "󰑐"
            iconFontSize: bottomChrome.s(15)
            accentColor: ThemeBackend.surface0
            textColor: ThemeBackend.text
            onClicked: { if (bottomChrome.widgetProxyItem) bottomChrome.widgetProxyItem.resetWidgetSize(); }
        }

        DeleteButton {
            id: closeBtn
            size: bottomChrome.s(34)
            cornerRadius: ThemeBackend.borderRadius
            iconFontSize: bottomChrome.s(18)
            onClicked: { if (bottomChrome.mode && bottomChrome.widgetProxyItem) bottomChrome.mode.removeWidget(bottomChrome.widgetProxyItem.wId); }
        }
    }

    RowLayout {
        spacing: bottomChrome.s(6)
        Layout.alignment: Qt.AlignHCenter

        Repeater {
            model: bottomChrome.widgetProxyItem ? WidgetRegistry.additionalSettings(bottomChrome.widgetProxyItem.wType, "bottom", bottomChrome.widgetProxyItem.wVariant) : []
            delegate: Loader {
                id: settingLoaderBottom
                Layout.alignment: Qt.AlignVCenter

                readonly property var currentSetting: modelData
                readonly property var currentProxy: bottomChrome.widgetProxyItem
                readonly property var currentModel: (bottomChrome.mode && bottomChrome.mode.activeWidgetsModel && currentProxy && currentProxy.wIndex >= 0 && currentProxy.wIndex < bottomChrome.mode.activeWidgetsModel.count) ? bottomChrome.mode.activeWidgetsModel.get(currentProxy.wIndex) : null
                readonly property var currentFace: bottomChrome.previewLoader ? bottomChrome.previewLoader.item : null

                sourceComponent: {
                    if (modelData.component) return modelData.component;
                    if (modelData.sourceComponent) return modelData.sourceComponent;
                    if (modelData.source || modelData.file) return null;
                    return defaultAdditionalButtonComponent;
                }
                source: {
                    if (modelData.component || modelData.sourceComponent) return "";
                    if (modelData.source) return Qt.resolvedUrl(modelData.source);
                    if (modelData.file) return Qt.resolvedUrl(modelData.file);
                    return "";
                }

                function setupControl() {
                    if (!item || !currentProxy) return;
                    try { if (item.settingData !== undefined) item.settingData = currentSetting; } catch (e) {}
                    try { if (item.typeData !== undefined) item.typeData = WidgetRegistry.types[currentProxy.wType]; } catch (e) {}
                    try { if (item.redactor !== undefined) item.redactor = bottomChrome.mode; } catch (e) {}
                    try { if (item.proxy !== undefined) item.proxy = currentProxy; } catch (e) {}
                    try { if (item.widgetProxy !== undefined) item.widgetProxy = currentProxy; } catch (e) {}
                    try { if (item.widgetData !== undefined) item.widgetData = currentModel; } catch (e) {}
                    try { if (item.item !== undefined) item.item = currentFace; } catch (e) {}
                    try { if (item.widget !== undefined) item.widget = currentFace || currentProxy; } catch (e) {}
                    try { if (item.targetWidget !== undefined) item.targetWidget = currentFace || currentProxy; } catch (e) {}
                    try { if (item.activeWidgetsModel !== undefined) item.activeWidgetsModel = bottomChrome.mode ? bottomChrome.mode.activeWidgetsModel : null; } catch (e) {}
                }

                onLoaded: setupControl()

                Connections {
                    target: bottomChrome.previewLoader
                    function onItemChanged() { settingLoaderBottom.setupControl(); }
                }

                Connections {
                    target: bottomChrome.widgetProxyItem
                    function onWIndexChanged() { settingLoaderBottom.setupControl(); }
                    function onWVariantChanged() { settingLoaderBottom.setupControl(); }
                }
            }
        }

        Rectangle {
            id: opacityPill
            implicitWidth: bottomChrome.s(280)
            implicitHeight: bottomChrome.s(34)
            color: Qt.alpha(ThemeBackend.surface0, 0.92)
            border.width: 1
            border.color: Qt.alpha(ThemeBackend.surface1, 0.7)
            radius: ThemeBackend.borderRadius

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: bottomChrome.s(10)
                anchors.rightMargin: bottomChrome.s(10)
                spacing: bottomChrome.s(8)

                Text {
                    id: opReadoutText
                    text: bottomChrome.widgetProxyItem ? (Math.round(bottomChrome.widgetProxyItem.wOpacity * 100) + "%") : "100%"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: bottomChrome.s(11)
                    font.bold: true
                    color: ThemeBackend.text
                    Layout.preferredWidth: bottomChrome.s(32)
                }

                Draggable {
                    id: opacitySlider
                    Layout.fillWidth: true
                    Layout.preferredHeight: bottomChrome.s(16)
                    Layout.alignment: Qt.AlignVCenter
                    from: 0.0
                    to: 100.0
                    value: bottomChrome.widgetProxyItem ? Math.round(bottomChrome.widgetProxyItem.wOpacity * 100) : 100
                    backgroundColor: ThemeBackend.surface1
                    accentColor: ThemeBackend.mauve
                    gradColor1: ThemeBackend.mauve
                    gradColor2: Qt.lighter(ThemeBackend.mauve, 1.05)
                    gradColor3: Qt.lighter(ThemeBackend.mauve, 1.10)
                    cornerRadius: ThemeBackend.borderRadius
                    handleSize: bottomChrome.s(16)
                    handleColor: Qt.lighter(ThemeBackend.mauve, 1.15)
                    handleHoverColor: Qt.lighter(ThemeBackend.mauve, 1.3)
                    handleDragColor: Qt.lighter(ThemeBackend.mauve, 1.45)
                    handleBorderColor: Qt.rgba(0, 0, 0, 0.2)
                    showValueBubble: false

                    Connections {
                        target: bottomChrome.widgetProxyItem
                        function onWOpacityChanged() {
                            opacitySlider.value = Math.round(bottomChrome.widgetProxyItem.wOpacity * 100);
                        }
                    }

                    onMoved: val => {
                        if (bottomChrome.itemModel) bottomChrome.itemModel.wOpacity = val / 100.0;
                        if (bottomChrome.widgetProxyItem) bottomChrome.widgetProxyItem.triggerSync();
                    }

                    onDragFinished: {
                        if (bottomChrome.widgetProxyItem) bottomChrome.widgetProxyItem.finalizeSync();
                    }
                }
            }
        }
    }
}
