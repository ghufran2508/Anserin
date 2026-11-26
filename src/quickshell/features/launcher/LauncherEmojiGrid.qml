import QtQuick
import QtQuick.Layouts
import "../../"

Item {
    id: emojiGridWrap
    property var hostRoot: null
    property var listModel: null
    property var searchInputItem: null

    property alias currentIndex: emojiGrid.currentIndex
    function resetScroll() { emojiGrid.resetScroll(); }
    function focusGrid() { emojiGrid.forceActiveFocus(); }

    function s(v) { return hostRoot ? hostRoot.s(v) : Scaler.s(v); }

    GridView {
        id: emojiGrid
        anchors.fill: parent
        clip: true
        model: emojiGridWrap.listModel
        cellWidth: width / 5
        cellHeight: emojiGridWrap.s(60)
        currentIndex: 0
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: emojiGridWrap.s(400)
        highlightFollowsCurrentItem: false

        Keys.forwardTo: emojiGridWrap.searchInputItem ? [emojiGridWrap.searchInputItem] : []

        Keys.onPressed: function(event) {
            if (event.text && event.text.length > 0 && event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter && event.key !== Qt.Key_Escape && event.key !== Qt.Key_Tab && event.key !== Qt.Key_Backtab) {
                if (emojiGridWrap.hostRoot) emojiGridWrap.hostRoot.grabInputFocus();
                if (emojiGridWrap.searchInputItem) emojiGridWrap.searchInputItem.text += event.text;
                event.accepted = true;
            }
        }

        function resetScroll() {
            emojiScrollAnim.stop();
            contentY = 0;
        }

        onContentYChanged: {
            if (contentY < 0 && !moving && !flicking) {
                contentY = 0;
            }
        }

        function ensureVisible(idx, animated) {
            if (!emojiGridWrap.listModel || idx < 0 || emojiGridWrap.listModel.count === 0) return;
            let row = Math.floor(idx / 5);
            let rowH = cellHeight;
            let itemTop = row * rowH;
            let itemBottom = itemTop + rowH;

            let curContentY = emojiScrollAnim.running ? emojiScrollAnim.to : contentY;
            let totalRows = Math.ceil(emojiGridWrap.listModel.count / 5);
            let totalH = Math.max(0, totalRows * rowH);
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
                    emojiScrollAnim.stop();
                    emojiScrollAnim.from = contentY;
                    emojiScrollAnim.to = newContentY;
                    emojiScrollAnim.start();
                } else {
                    emojiScrollAnim.stop();
                    contentY = newContentY;
                }
            }
        }

        onCurrentIndexChanged: {
            if (currentIndex >= 0 && emojiGridWrap.hostRoot) {
                ensureVisible(currentIndex, emojiGridWrap.hostRoot.isKeyboardNav);
            }
        }

        NumberAnimation {
            id: emojiScrollAnim
            target: emojiGrid
            property: "contentY"
            duration: 220
            easing.type: Easing.OutCubic
        }

        delegate: Item {
            id: emojiDelegateRoot
            width: emojiGrid.cellWidth
            height: emojiGrid.cellHeight
            clip: false

            readonly property bool isSelected: index === emojiGrid.currentIndex

            opacity: emojiGridWrap.hostRoot ? emojiGridWrap.hostRoot.getItemOpacity(Math.floor(index / 5)) : 1.0
            transform: Translate {
                y: emojiGridWrap.s(15) * (1.0 - (emojiGridWrap.hostRoot ? emojiGridWrap.hostRoot.getItemProgress(Math.floor(index / 5)) : 1.0))
            }

            Item {
                id: emojiDelegateContent
                anchors.fill: parent
                anchors.margins: emojiGridWrap.s(3)

                scale: emojiMa.pressed ? 0.92 : (emojiDelegateRoot.isSelected ? 1.04 : (emojiMa.containsMouse ? 1.02 : 1.0))
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack; easing.overshoot: 1.25 } }

                Rectangle {
                    id: emojiBg
                    anchors.fill: parent
                    radius: ThemeBackend.borderRadius
                    color: emojiDelegateRoot.isSelected
                           ? ThemeBackend.mauve
                           : (emojiMa.containsMouse ? Qt.alpha(ThemeBackend.surface1, 0.7) : Qt.alpha(ThemeBackend.surface0, 0.45))
                    border.width: emojiDelegateRoot.isSelected ? 0 : 1
                    border.color: emojiDelegateRoot.isSelected ? "transparent" : Qt.alpha(ThemeBackend.surface2, 0.3)
                    Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: emojiGridWrap.s(4)
                    spacing: emojiGridWrap.s(1)

                    Text {
                        Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                        text: model.emoji
                        font.pixelSize: emojiGridWrap.s(22)
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                        text: model.name
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: emojiGridWrap.s(9)
                        font.weight: emojiDelegateRoot.isSelected ? Font.Bold : Font.Normal
                        color: emojiDelegateRoot.isSelected ? ThemeBackend.crust : ThemeBackend.subtext0
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                        maximumLineCount: 1
                        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }
                }

                MouseArea {
                    id: emojiMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (emojiGridWrap.hostRoot) {
                            emojiGridWrap.hostRoot.isKeyboardNav = false;
                            emojiGrid.currentIndex = index;
                            emojiGridWrap.hostRoot.activateEmoji(index);
                        }
                    }
                    onEntered: {
                        if (emojiGridWrap.hostRoot && !emojiGridWrap.hostRoot.isKeyboardNav) {
                            emojiGrid.currentIndex = index;
                        }
                    }
                }
            }
        }
    }
}
