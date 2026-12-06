import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../ui"

// Searchable application picker shown when Dock is in edit mode.
Item {
    id: appPicker
    required property var hostWin
    required property Item hostContainer
    required property var filteredModel
    property alias searchInput: pickerSearchInput

    // made only while the dock is being edited (Dock.qml loads it); "shown" turns on one tick after creation so it
    // still fades and pops in
    property bool shown: false
    Component.onCompleted: Qt.callLater(() => { appPicker.shown = true; })

    visible: hostWin.editMode || opacity > 0.001
    opacity: hostWin.editMode && shown ? 1.0 : 0.0
    scale: hostWin.editMode && shown ? 1.0 : 0.94
    z: 100

    Behavior on opacity {
        enabled: hostWin.initialized && !hostWin.positionChanging
        NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
    }
    Behavior on scale {
        enabled: hostWin.initialized && !hostWin.positionChanging
        NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
    }

    width: Math.min(hostWin.effectiveWindowWidth - hostWin.s(16), hostWin.isVertical ? hostWin.s(320) : hostWin.s(480))

    readonly property int maxPickerItems: hostWin.isVertical ? 9 : 6
    property int targetItemCount: {
        if (filteredModel.count > 0) {
            return Math.min(filteredModel.count, maxPickerItems);
        }
        return maxPickerItems;
    }
    property real targetPickerHeight: hostWin.s(70) + (targetItemCount * hostWin.s(48))
    property real animatedPickerHeight: targetPickerHeight
    Behavior on animatedPickerHeight {
        enabled: hostWin.initialized && !hostWin.positionChanging
        NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
    }

    height: animatedPickerHeight

    x: {
        if (!hostWin.isVertical) return Math.round((hostWin.effectiveWindowWidth - width) / 2);
        if (hostWin.dockPosition === "left") {
            return Math.round(hostContainer.x + hostContainer.width + hostWin.s(12));
        }
        if (hostWin.dockPosition === "right") {
            return Math.round(hostContainer.x - width - hostWin.s(12));
        }
        return Math.round((hostWin.effectiveWindowWidth - width) / 2);
    }

    y: {
        if (hostWin.isVertical) return Math.round((hostWin.effectiveWindowHeight - height) / 2);
        if (hostWin.dockPosition === "top") {
            return Math.round(hostContainer.y + hostContainer.height + hostWin.s(12));
        }
        if (hostWin.dockPosition === "bottom") {
            return Math.round(hostContainer.y - height - hostWin.s(12));
        }
        return Math.round((hostWin.effectiveWindowHeight - height) / 2);
    }

    Rectangle {
        anchors.fill: parent
        radius: ThemeBackend.borderRadius <= 16 ? ThemeBackend.borderRadius * 1.5 : 24
        color: (tileGlass1.active ? "transparent" : ThemeBackend.base)
        GlassFill { id: tileGlass1; anchors.fill: parent; radius: parent.radius; tintColor: ThemeBackend.surface0; tintAmount: ThemeBackend.glassTint; sharp: true; frost: ThemeBackend.glassFrost; rim: 0.9; z: -1 }
        border.width: 1
        border.color: Qt.alpha(ThemeBackend.surface1, 0.45)
        clip: true

        Item {
            id: pickerContent
            anchors.fill: parent
            anchors.margins: hostWin.s(12)

            readonly property bool isSearchAtBottom: hostWin.dockPosition === "top"

            RowLayout {
                id: pickerSearchRow
                anchors.left: parent.left
                anchors.right: parent.right
                y: pickerContent.isSearchAtBottom ? (parent.height - height) : 0
                height: hostWin.s(34)
                spacing: hostWin.s(8)

                Input {
                    id: pickerSearchInput
                    Layout.fillWidth: true
                    Layout.preferredHeight: hostWin.s(34)
                    placeholderText: I18n.t("guide.dock.picker.search", "Search apps...")
                    baseColor: ThemeBackend.surface0
                    accentColor: ThemeBackend.mauve
                    textColor: ThemeBackend.text
                    subTextColor: ThemeBackend.subtext0
                    borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
                    cornerRadius: ThemeBackend.borderRadius
                    fontPixelSize: hostWin.s(11)
                    showClearButton: true
                    focus: hostWin.editMode
                    onTextEdited: function(newText) {
                        hostWin.filterPickerApps(newText);
                    }
                    onCleared: {
                        hostWin.filterPickerApps("");
                    }
                    Keys.onEscapePressed: function(event) {
                        hostWin.setEditMode(false);
                        event.accepted = true;
                    }
                }

                ClickButton {
                    implicitHeight: hostWin.s(34)
                    maxWidth: hostWin.s(70)
                    cornerRadius: ThemeBackend.borderRadius
                    buttonText: I18n.t("guide.dock.picker.done", "Done")
                    accentColor: ThemeBackend.mauve
                    textColor: ThemeBackend.crust
                    textFontSize: hostWin.s(11)
                    onClicked: {
                        hostWin.setEditMode(false);
                    }
                }
            }

            Rectangle {
                id: pickerDivider
                anchors.left: parent.left
                anchors.right: parent.right
                y: pickerContent.isSearchAtBottom
                   ? (pickerSearchRow.y - hostWin.s(10) - height)
                   : (pickerSearchRow.y + pickerSearchRow.height + hostWin.s(10))
                height: 1
                color: Qt.alpha(ThemeBackend.surface1, 0.3)
            }

            Item {
                id: pickerListWrapper
                anchors.left: parent.left
                anchors.right: parent.right
                y: pickerContent.isSearchAtBottom ? 0 : (pickerDivider.y + pickerDivider.height + hostWin.s(10))
                height: pickerContent.isSearchAtBottom
                        ? Math.max(0, pickerDivider.y - hostWin.s(10))
                        : Math.max(0, parent.height - y)
                clip: true

                ListView {
                    id: pickerList
                    anchors.fill: parent
                    clip: true
                    model: appPicker.filteredModel
                    spacing: hostWin.s(4)
                    boundsBehavior: Flickable.StopAtBounds

                    ScrollBar.vertical: ScrollBar {
                        active: parent.moving || parent.movingVertically
                        width: hostWin.s(4)
                        policy: ScrollBar.AsNeeded
                        contentItem: Rectangle {
                            implicitWidth: hostWin.s(4)
                            radius: hostWin.s(2)
                            color: ThemeBackend.surface2
                        }
                    }

                    property Item hoverItem: null

                    GlassLens {
                        id: pickerLens
                        z: -1
                        follow: pickerList.hoverItem
                        radius: ThemeBackend.borderRadius
                        tintColor: ThemeBackend.surface0
                        tintAmount: 0.3
                        shadow: 0
                        restPress: 0.2
                        magnify: hostWin.s(4)
                        press: pickerList.hoverItem && pickerList.hoverItem.pressed ? 0.8 : 0
                    }

                    delegate: Rectangle {
                        id: pickerDelegate
                        required property var modelData
                        required property int index
                        readonly property bool pressed: pickerMa.pressed
                        readonly property bool lensWanted: pickerMa.containsMouse && !isAdded

                        onLensWantedChanged: {
                            if (lensWanted) pickerList.hoverItem = pickerDelegate;
                            else if (pickerList.hoverItem === pickerDelegate) pickerList.hoverItem = null;
                        }
                        Component.onDestruction: {
                            if (pickerList.hoverItem === pickerDelegate) pickerList.hoverItem = null;
                        }

                        width: pickerList.width - hostWin.s(6)
                        height: hostWin.s(44)
                        radius: ThemeBackend.borderRadius
                        readonly property var resolvedItem: (modelData !== undefined && modelData) ? modelData : model
                        readonly property bool isAdded: hostWin.isAppInDock(resolvedItem.id || "")

                        color: isAdded ? ThemeBackend.mauve : ((pickerMa.containsMouse && pickerLens.glassActive) ? "transparent" : (pickerMa.containsMouse ? Qt.alpha(ThemeBackend.surface1, 0.4) : Qt.alpha(ThemeBackend.surface0, 0.25)))
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 150 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: hostWin.s(8)
                            anchors.rightMargin: hostWin.s(8)
                            spacing: hostWin.s(8)

                            Rectangle {
                                implicitWidth: hostWin.s(28)
                                implicitHeight: hostWin.s(28)
                                Layout.alignment: Qt.AlignVCenter
                                radius: Math.round(hostWin.s(28) * 0.28)
                                color: pickerDelegate.isAdded ? Qt.tint(ThemeBackend.surface0, Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.2)) : ThemeBackend.surface0
                                clip: true

                                Image {
                                    id: pIcon
                                    anchors.fill: parent
                                    anchors.margins: hostWin.s(3)
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: false
                                    smooth: true
                                    mipmap: true
                                    // decode at twice the drawn size, not the icon file's own (often 256-512 px)
                                    sourceSize: Qt.size(hostWin.s(44), hostWin.s(44))
                                    property bool failedLoad: false

                                    visible: source !== "" && status === Image.Ready && !failedLoad

                                    source: {
                                        let ic = pickerDelegate.resolvedItem.icon || "";
                                        if (!ic) return "";
                                        if (ic.startsWith("file://") || ic.startsWith("image://") || ic.startsWith("http://") || ic.startsWith("https://")) return ic;
                                        return ic.startsWith("/") ? "file://" + ic : "image://icon/" + ic;
                                    }

                                    onStatusChanged: {
                                        if (status === Image.Error) failedLoad = true;
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: pIcon.source === "" || pIcon.failedLoad || pIcon.status === Image.Error
                                    text: pickerDelegate.resolvedItem.name ? pickerDelegate.resolvedItem.name.charAt(0).toUpperCase() : "?"
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: hostWin.s(12)
                                    font.bold: true
                                    color: pickerDelegate.isAdded ? ThemeBackend.mauve : ThemeBackend.text
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: hostWin.s(1)

                                Text {
                                    text: pickerDelegate.resolvedItem.name || pickerDelegate.resolvedItem.id || ""
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: hostWin.s(11)
                                    font.weight: pickerDelegate.isAdded ? Font.Bold : Font.Medium
                                    color: pickerDelegate.isAdded ? ThemeBackend.crust : ThemeBackend.text
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                }

                                Text {
                                    text: pickerDelegate.resolvedItem.comment || pickerDelegate.resolvedItem.id || ""
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: hostWin.s(9)
                                    color: pickerDelegate.isAdded ? ThemeBackend.crust : ThemeBackend.subtext0
                                    opacity: pickerDelegate.isAdded ? 0.9 : 0.85
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                }
                            }
                        }

                        MouseArea {
                            id: pickerMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (typeof Sounds !== "undefined") {
                                    Sounds.playSfx("reusables/iconbutton/click.wav");
                                }
                                if (pickerDelegate.isAdded) {
                                    hostWin.removeAppByDesktopId(pickerDelegate.resolvedItem.id);
                                } else {
                                    hostWin.addApp(pickerDelegate.resolvedItem);
                                }
                            }
                        }
                    }

                    Item {
                        anchors.fill: parent
                        visible: appPicker.filteredModel.count === 0

                        Text {
                            anchors.centerIn: parent
                            text: I18n.t("guide.dock.picker.empty", "No matching applications")
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: hostWin.s(11)
                            color: ThemeBackend.subtext0
                        }
                    }
                }
            }
        }
    }
}
