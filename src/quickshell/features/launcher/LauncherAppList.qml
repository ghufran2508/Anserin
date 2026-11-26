import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../"
import "../../ui"

Item {
    id: appListWrap
    property var hostRoot: null
    property var listModel: null
    property var searchInputItem: null
    property bool introRunning: false

    property alias currentIndex: appList.currentIndex
    function resetScroll() { appList.resetScroll(); }
    function focusList() { appList.forceActiveFocus(); }

    function s(v) { return hostRoot ? hostRoot.s(v) : Scaler.s(v); }

    NumberAnimation {
        id: scrollAnim
        target: appList
        property: "contentY"
        duration: 260
        easing.type: Easing.OutCubic
    }

    ListView {
        id: appList
        anchors.fill: parent
        clip: true
        model: appListWrap.listModel
        spacing: appListWrap.s(4)
        currentIndex: 0
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: appListWrap.s(500)
        highlightFollowsCurrentItem: false

        Keys.forwardTo: appListWrap.searchInputItem ? [appListWrap.searchInputItem] : []

        Keys.onPressed: function(event) {
            if (event.text && event.text.length > 0 && event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter && event.key !== Qt.Key_Escape && event.key !== Qt.Key_Tab && event.key !== Qt.Key_Backtab) {
                if (appListWrap.hostRoot) appListWrap.hostRoot.grabInputFocus();
                if (appListWrap.searchInputItem) appListWrap.searchInputItem.text += event.text;
                event.accepted = true;
            }
        }

        function getItemY(idx) {
            return idx * (appListWrap.s(44) + spacing);
        }

        function resetScroll() {
            scrollAnim.stop();
            contentY = 0;
        }

        onContentYChanged: {
            if (contentY < 0 && !moving && !flicking) {
                contentY = 0;
            }
        }

        function ensureVisible(idx, animated) {
            if (!appListWrap.listModel || idx < 0 || appListWrap.listModel.count === 0) return;
            let itemH = appListWrap.s(44);
            let step = itemH + spacing;
            let itemTop = idx * step;
            let itemBottom = itemTop + itemH;

            let curContentY = scrollAnim.running ? scrollAnim.to : contentY;
            let totalH = Math.max(0, appListWrap.listModel.count * step - spacing);
            let maxScroll = Math.max(0, totalH - height);
            let newContentY = curContentY;

            if (itemTop < curContentY) {
                newContentY = itemTop;
            } else if (itemBottom > curContentY + height) {
                newContentY = itemBottom - height;
            }

            newContentY = Math.max(0, Math.min(maxScroll, newContentY));

            if (Math.abs(newContentY - contentY) > 0.5) {
                if (animated) {
                    scrollAnim.stop();
                    scrollAnim.from = contentY;
                    scrollAnim.to = newContentY;
                    scrollAnim.start();
                } else {
                    scrollAnim.stop();
                    contentY = newContentY;
                }
            }
        }

        onCurrentIndexChanged: {
            if (currentIndex >= 0 && appListWrap.hostRoot) {
                ensureVisible(currentIndex, appListWrap.hostRoot.isKeyboardNav);
            }
        }

        Rectangle {
            id: morphHighlight
            parent: appList.contentItem
            z: 0
            visible: opacity > 0.001
            opacity: (appList.count > 0 && appList.currentIndex >= 0 && appListWrap.hostRoot)
                     ? appListWrap.hostRoot.getItemOpacity(appList.currentIndex)
                     : 0.0
            Behavior on opacity {
                enabled: !appListWrap.introRunning
                NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
            }
            x: 0
            width: appList.width
            height: appListWrap.s(44)
            radius: ThemeBackend.borderRadius
            color: ThemeBackend.mauve

            property real targetY: (appList.currentIndex >= 0 && appListWrap.listModel && appListWrap.listModel.count > 0)
                                   ? appList.getItemY(appList.currentIndex)
                                   : 0
            y: targetY

            transform: Translate {
                x: appListWrap.s(-20) * (1.0 - (appListWrap.hostRoot ? appListWrap.hostRoot.getItemProgress(appList.currentIndex) : 1.0))
            }

            Behavior on y {
                enabled: appListWrap.hostRoot ? appListWrap.hostRoot.isKeyboardNav : false
                NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
            }
        }

        property Item hoverItem: null

        GlassLens {
            id: rowHoverLens
            parent: appList.contentItem
            z: 0.5
            follow: appList.hoverItem
            radius: ThemeBackend.borderRadius
            tintColor: ThemeBackend.surface0
            tintAmount: 0.3
            shadow: 0
            restPress: 0.2
            magnify: appListWrap.s(4)
            press: appList.hoverItem && appList.hoverItem.pressed ? 0.8 : 0
        }

        delegate: Item {
            id: delegateRoot
            width: ListView.view ? ListView.view.width : 0
            height: appListWrap.s(44)
            clip: false
            z: 1

            property bool isSelected: index === appList.currentIndex
            readonly property bool pressed: ma.pressed
            readonly property bool lensWanted: ma.containsMouse && !isSelected

            onLensWantedChanged: {
                if (lensWanted) appList.hoverItem = delegateRoot;
                else if (appList.hoverItem === delegateRoot) appList.hoverItem = null;
            }
            Component.onDestruction: {
                if (appList.hoverItem === delegateRoot) appList.hoverItem = null;
            }

            opacity: appListWrap.hostRoot ? appListWrap.hostRoot.getItemOpacity(index) : 1.0
            transform: Translate {
                x: appListWrap.s(-20) * (1.0 - (appListWrap.hostRoot ? appListWrap.hostRoot.getItemProgress(index) : 1.0))
            }

            Item {
                id: delegateContent
                anchors.fill: parent

                scale: ma.pressed ? 0.98 : 1.0
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }

                Rectangle {
                    anchors.fill: parent
                    radius: ThemeBackend.borderRadius
                    color: ThemeBackend.surface0
                    opacity: ma.containsMouse && !delegateRoot.isSelected && !rowHoverLens.glassActive ? 0.45 : 0
                    Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutSine } }
                }

                RowLayout {
                    layoutDirection: I18n.layoutDirection
                    anchors.fill: parent
                    anchors.margins: appListWrap.s(6)
                    anchors.leftMargin: I18n.rtl ? appListWrap.s(10) : (appListWrap.s(10) + (delegateRoot.isSelected ? appListWrap.s(2) : 0))
                    anchors.rightMargin: I18n.rtl ? (appListWrap.s(10) + (delegateRoot.isSelected ? appListWrap.s(2) : 0)) : appListWrap.s(10)
                    spacing: appListWrap.s(10)

                    Behavior on anchors.leftMargin { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }
                    Behavior on anchors.rightMargin { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }

                    Item {
                        id: delegateIconArea
                        Layout.preferredWidth: appListWrap.s(32)
                        Layout.preferredHeight: appListWrap.s(32)
                        Layout.alignment: Qt.AlignVCenter

                        readonly property real boxRadius: appListWrap.s(8)
                        readonly property real boxPadding: appListWrap.s(4)

                        Rectangle {
                            anchors.fill: parent
                            anchors.topMargin: appListWrap.s(1.5)
                            anchors.bottomMargin: -appListWrap.s(1.5)
                            radius: parent.boxRadius
                            color: Qt.rgba(0, 0, 0, 0.12)
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.boxRadius
                            color: delegateRoot.isSelected ? Qt.tint(ThemeBackend.surface2, Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.2)) : ThemeBackend.surface2
                            Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        }

                        Rectangle {
                            id: iconContainer
                            anchors.fill: parent
                            anchors.margins: parent.boxPadding
                            radius: Math.max(0, parent.boxRadius - parent.boxPadding)
                            color: "transparent"
                            clip: true

                            Image {
                                id: delegateIcon
                                anchors.fill: parent
                                cache: false
                                visible: (!model.fontIcon || model.fontIcon === "") && source !== "" && status === Image.Ready
                                source: {
                                    if (model.fontIcon && model.fontIcon !== "") return "";
                                    let ic = model.icon || "";
                                    if (!ic) return "";
                                    if (ic.startsWith("file://") || ic.startsWith("image://") || ic.startsWith("http://") || ic.startsWith("https://")) return ic;
                                    if (ic.startsWith("/")) return "file://" + ic;
                                    let baseName = ic.replace(/\.(png|svg|xpm|ico)$/i, "");
                                    if (typeof Quickshell !== "undefined" && typeof Quickshell.iconPath === "function") {
                                        let resolved = Quickshell.iconPath(ic) || Quickshell.iconPath(baseName);
                                        if (resolved && resolved.length > 0) {
                                            return resolved.startsWith("/") ? ("file://" + resolved) : resolved;
                                        }
                                    }
                                    return "image://icon/" + baseName;
                                }
                                sourceSize: Qt.size(64, 64)
                                fillMode: Image.PreserveAspectFit
                                asynchronous: false
                                smooth: true
                                mipmap: true
                            }

                            Text {
                                id: delegateFontIcon
                                anchors.centerIn: parent
                                visible: !delegateIcon.visible
                                text: {
                                    if (model.fontIcon && model.fontIcon !== "") return model.fontIcon;
                                    if (model.isCalc) return "󰃬";
                                    if (model.isCommand) return "󰆍";
                                    return "󰵆";
                                }
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: appListWrap.s(16)
                                color: delegateRoot.isSelected ? ThemeBackend.mauve : ThemeBackend.subtext0
                                verticalAlignment: Text.AlignVCenter
                                horizontalAlignment: Text.AlignHCenter
                                Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutCubic } }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: appListWrap.s(1)

                        Text {
                            id: delegateText
                            Layout.fillWidth: true
                            text: model.name
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: appListWrap.s(12)
                            font.weight: delegateRoot.isSelected ? Font.Bold : Font.Medium
                            color: delegateRoot.isSelected ? ThemeBackend.crust : ThemeBackend.text
                            horizontalAlignment: I18n.textAlignment
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                            Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        }

                        Text {
                            id: delegateDesc
                            Layout.fillWidth: true
                            visible: model.description !== undefined && model.description !== null && model.description !== ""
                            text: model.description || ""
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: appListWrap.s(10)
                            font.weight: Font.Normal
                            color: delegateRoot.isSelected ? ThemeBackend.crust : ThemeBackend.subtext0
                            horizontalAlignment: I18n.textAlignment
                            opacity: delegateRoot.isSelected ? 0.9 : 0.85
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                            Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        }
                    }
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (appListWrap.hostRoot) {
                            appListWrap.hostRoot.isKeyboardNav = false;
                            appList.currentIndex = index;
                            appListWrap.hostRoot.activateIndex(index);
                        }
                    }
                }
            }
        }
    }
}
