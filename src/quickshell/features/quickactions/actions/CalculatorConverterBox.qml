import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../ui"
import "CalculatorEngine.js" as Engine
import "ConverterEngine.js" as Conv

Rectangle {
    id: converterBox
    property var hostRoot: null
    readonly property alias convInput: convInput

    function s(v) { return hostRoot ? hostRoot.s(v) : Scaler.s(v); }

    function closePopups() {
        cancelAllSearches();
    }

    function cancelAllSearches() {
        convCategoryDropdown.cancelSearch();
        convFromDropdown.cancelSearch();
        convToDropdown.cancelSearch();
    }

    radius: ThemeBackend.borderRadius
    clip: true
    color: convGlass.active ? "transparent" : Qt.alpha(ThemeBackend.surface0, 1.0)

    GlassFill {
        id: convGlass
        anchors.fill: parent
        radius: parent.radius
        tintColor: ThemeBackend.surface0
        tintAmount: 0.3
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: converterBox.s(12)
        spacing: converterBox.s(10)

        Dropdown {
            id: convCategoryDropdown
            Layout.fillWidth: true
            Layout.preferredHeight: converterBox.s(34)
            fuzzySearch: false
            options: {
                let dummy = I18n.currentLang;
                return Conv.CATEGORIES.map(c => I18n.t("quickactions.calculator.converter." + c));
            }
            accentColor: ThemeBackend.blue
            baseColor: ThemeBackend.surface1
            hoverColor: ThemeBackend.surface2
            dropdownColor: ThemeBackend.surface0
            borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
            textColor: ThemeBackend.text
            activeTextColor: ThemeBackend.mantle
            cornerRadius: ThemeBackend.borderRadius
            fontPixelSize: Math.round(converterBox.s(12))
            onSelected: function(index, value) {
                if (converterBox.hostRoot) converterBox.hostRoot.convCategory = Conv.CATEGORIES[index];
            }
            Binding { target: convCategoryDropdown; property: "currentIndex"; value: converterBox.hostRoot ? Conv.CATEGORIES.indexOf(converterBox.hostRoot.convCategory) : 0 }
        }

        Item { Layout.fillHeight: true }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: converterBox.s(6)

            Input {
                id: convInput
                Layout.fillWidth: true
                Layout.preferredHeight: converterBox.s(48)
                baseColor: ThemeBackend.surface1
                accentColor: ThemeBackend.blue
                textColor: ThemeBackend.text
                subTextColor: ThemeBackend.subtext0
                cornerRadius: ThemeBackend.borderRadius
                horizontalPadding: converterBox.s(12)
                fontPixelSize: Math.round(converterBox.s(24))
                placeholderText: "0"
                isWidgetVisible: converterBox.hostRoot ? (converterBox.hostRoot.visible && converterBox.hostRoot.converter) : false
                onTextEdited: newText => {
                    let clean = Engine.sanitizeTyped(newText);
                    if (converterBox.hostRoot) converterBox.hostRoot.setConvAmount(clean);
                }
            }

            Dropdown {
                id: convFromDropdown
                Layout.fillWidth: true
                Layout.preferredHeight: converterBox.s(34)
                fuzzySearch: converterBox.hostRoot ? (converterBox.hostRoot.convCategory === "currency") : false
                searchOnOpen: converterBox.hostRoot ? (converterBox.hostRoot.convCategory === "currency") : false
                searchPlaceholderText: (converterBox.hostRoot && converterBox.hostRoot.convCategory === "currency") ? (function() { let dummy = I18n.currentLang;
                    return I18n.t("quickactions.calculator.converter.search"); })() : ""
                subTextColor: ThemeBackend.subtext0
                options: converterBox.hostRoot ? converterBox.hostRoot.convUnitLabels : []
                accentColor: ThemeBackend.blue
                baseColor: ThemeBackend.surface1
                hoverColor: ThemeBackend.surface2
                dropdownColor: ThemeBackend.surface0
                borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
                textColor: ThemeBackend.text
                activeTextColor: ThemeBackend.mantle
                cornerRadius: ThemeBackend.borderRadius
                fontPixelSize: Math.round(converterBox.s(12))
                onSelected: function(index, value) {
                    if (converterBox.hostRoot) converterBox.hostRoot.setUnit(0, converterBox.hostRoot.convUnitIds[index]);
                }
                Binding { target: convFromDropdown; property: "currentIndex"; value: converterBox.hostRoot ? converterBox.hostRoot.convUnitIds.indexOf(converterBox.hostRoot.convFrom) : 0 }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: converterBox.s(32)

            IconButton {
                anchors.centerIn: parent
                size: converterBox.s(32)
                cornerRadius: ThemeBackend.borderRadius
                buttonIcon: "󰓡"
                iconFontSize: converterBox.s(15)
                accentColor: ThemeBackend.surface1
                textColor: ThemeBackend.text
                onClicked: { if (converterBox.hostRoot) converterBox.hostRoot.swapUnits(); }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: converterBox.s(6)

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: converterBox.s(48)
                radius: ThemeBackend.borderRadius
                color: Qt.alpha(ThemeBackend.surface1, 1.0)

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: converterBox.s(12)
                    anchors.rightMargin: converterBox.s(12)
                    text: (converterBox.hostRoot && converterBox.hostRoot.convResultText !== "") ? converterBox.hostRoot.convResultText : "0"
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                    color: resultCopyMouse.containsMouse ? ThemeBackend.blue : ThemeBackend.text
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: Math.round(converterBox.s(24))
                    font.bold: true
                }

                MouseArea {
                    id: resultCopyMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { if (converterBox.hostRoot) converterBox.hostRoot.copyDisplay(); }
                }
            }

            Dropdown {
                id: convToDropdown
                Layout.fillWidth: true
                Layout.preferredHeight: converterBox.s(34)
                fuzzySearch: converterBox.hostRoot ? (converterBox.hostRoot.convCategory === "currency") : false
                searchOnOpen: converterBox.hostRoot ? (converterBox.hostRoot.convCategory === "currency") : false
                searchPlaceholderText: (converterBox.hostRoot && converterBox.hostRoot.convCategory === "currency") ? (function() { let dummy = I18n.currentLang;
                    return I18n.t("quickactions.calculator.converter.search"); })() : ""
                subTextColor: ThemeBackend.subtext0
                options: converterBox.hostRoot ? converterBox.hostRoot.convUnitLabels : []
                accentColor: ThemeBackend.blue
                baseColor: ThemeBackend.surface1
                hoverColor: ThemeBackend.surface2
                dropdownColor: ThemeBackend.surface0
                borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
                textColor: ThemeBackend.text
                activeTextColor: ThemeBackend.mantle
                cornerRadius: ThemeBackend.borderRadius
                fontPixelSize: Math.round(converterBox.s(12))
                onSelected: function(index, value) {
                    if (converterBox.hostRoot) converterBox.hostRoot.setUnit(1, converterBox.hostRoot.convUnitIds[index]);
                }
                Binding { target: convToDropdown; property: "currentIndex"; value: converterBox.hostRoot ? converterBox.hostRoot.convUnitIds.indexOf(converterBox.hostRoot.convTo) : 0 }
            }
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: converterBox.s(30)
            spacing: converterBox.s(6)

            Text {
                Layout.fillWidth: true
                text: converterBox.hostRoot ? converterBox.hostRoot.convStatus : ""
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                color: (converterBox.hostRoot && converterBox.hostRoot.ratesStatus === "error") ? ThemeBackend.red : ThemeBackend.subtext0
                font.family: ThemeBackend.fontFamily
                font.pixelSize: converterBox.s(11)
            }

            IconButton {
                visible: converterBox.hostRoot ? (converterBox.hostRoot.convCategory === "currency") : false
                enabled: converterBox.hostRoot ? (converterBox.hostRoot.ratesStatus !== "loading") : false
                size: converterBox.s(30)
                cornerRadius: ThemeBackend.borderRadius
                buttonIcon: "󰑐"
                iconFontSize: converterBox.s(15)
                accentColor: ThemeBackend.surface1
                textColor: ThemeBackend.text
                onClicked: { if (converterBox.hostRoot) converterBox.hostRoot.fetchRates(); }
            }
        }
    }
}
