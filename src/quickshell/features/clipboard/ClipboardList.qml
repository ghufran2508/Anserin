import QtQuick
import QtQuick.Controls
import "../../"
import "../../ui"
import "."

Item {
    id: listRoot

    property var hostWin: null
    property var clipModel: null
    property var searchInputItem: null
    property var dragCoordItem: null
    property bool fetcherRunning: false

    property alias currentIndex: clipList.currentIndex
    readonly property alias currentItem: clipList.currentItem
    readonly property alias listView: clipList

    function resetScroll() { clipList.resetScroll(); }
    function ensureVisible(idx, animated) { clipList.ensureVisible(idx, animated); }
    function focusList() { clipList.forceActiveFocus(); }

    clip: true

    NumberAnimation {
        id: scrollAnim
        target: clipList
        property: "contentY"
        duration: 260
        easing.type: Easing.OutCubic
    }

    ListView {
        id: clipList
        anchors.fill: parent
        clip: true
        model: listRoot.clipModel
        spacing: hostWin ? hostWin.s(4) : 4
        currentIndex: 0
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: hostWin ? hostWin.s(600) : 600
        interactive: (hostWin ? !hostWin.isClearingClips : true) && (contentHeight > height)

        highlightFollowsCurrentItem: false

        Keys.forwardTo: listRoot.searchInputItem ? [listRoot.searchInputItem] : []

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Backspace) {
                if (hostWin) hostWin.grabInputFocus();
                if (listRoot.searchInputItem && listRoot.searchInputItem.text.length > 0) {
                    listRoot.searchInputItem.text = listRoot.searchInputItem.text.slice(0, -1);
                }
                event.accepted = true;
                return;
            }
            if (event.text && event.text.length > 0 && event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter && event.key !== Qt.Key_Escape && event.key !== Qt.Key_Tab && event.key !== Qt.Key_Backtab && event.key !== Qt.Key_Delete) {
                if (hostWin) hostWin.grabInputFocus();
                if (listRoot.searchInputItem) listRoot.searchInputItem.text += event.text;
                event.accepted = true;
            }
        }

        function resetScroll() {
            scrollAnim.stop();
            positionViewAtBeginning();
            contentY = 0;
        }

        function getItemBounds(idx) {
            if (!listRoot.clipModel || idx < 0 || idx >= listRoot.clipModel.count) return null;
            let secH = hostWin ? hostWin.s(22) : 22;
            let defaultH = hostWin ? hostWin.s(52) : 52;
            let itemObj = itemAtIndex(idx);
            let isFirstInSection = false;
            let curItem = listRoot.clipModel.get(idx);
            if (curItem) {
                if (idx === 0) {
                    isFirstInSection = (curItem.sectionCategory !== undefined && curItem.sectionCategory !== "");
                } else {
                    let prevItem = listRoot.clipModel.get(idx - 1);
                    if (prevItem && curItem.sectionCategory !== prevItem.sectionCategory) {
                        isFirstInSection = true;
                    }
                }
            }

            if (itemObj) {
                let topY = Math.max(0, itemObj.y - (isFirstInSection ? secH : 0));
                let botY = itemObj.y + itemObj.height;
                return { top: topY, bottom: botY };
            }

            let curY = 0;
            let prevSec = "";
            for (let i = 0; i <= idx; i++) {
                let m = listRoot.clipModel.get(i);
                if (!m) break;
                let sec = m.sectionCategory || "";
                let hasSec = (sec !== "" && sec !== prevSec);
                if (hasSec) {
                    curY += secH;
                    prevSec = sec;
                }
                let h = defaultH;
                let obj = itemAtIndex(i);
                if (obj) {
                    h = obj.height;
                }
                if (i === idx) {
                    let topY = Math.max(0, curY - (hasSec ? secH : 0));
                    let botY = curY + h;
                    return { top: topY, bottom: botY };
                }
                curY += h + spacing;
            }
            return { top: Math.max(0, curY), bottom: curY + defaultH };
        }

        function ensureVisible(idx, animated) {
            if (!listRoot.clipModel || idx < 0 || listRoot.clipModel.count === 0) return;
            let bounds = getItemBounds(idx);
            if (!bounds) return;

            let curContentY = scrollAnim.running ? scrollAnim.to : contentY;
            let maxScroll = Math.max(0, Math.max(contentHeight, bounds.bottom) - height);
            let newContentY = curContentY;

            if (bounds.top < curContentY) {
                newContentY = bounds.top;
            } else if (bounds.bottom > curContentY + height) {
                newContentY = bounds.bottom - height;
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

        onMovementStarted: scrollAnim.stop()

        onCurrentIndexChanged: {
            if (currentIndex >= 0 && hostWin) {
                ensureVisible(currentIndex, hostWin.isKeyboardNav);
            }
        }

        section.property: "sectionCategory"
        section.criteria: ViewSection.FullString
        section.delegate: Item {
            width: ListView.view ? ListView.view.width : 0
            height: hostWin ? hostWin.s(22) : 22
            Text {
                anchors.fill: parent
                anchors.leftMargin: hostWin ? hostWin.s(4) : 4
                anchors.rightMargin: hostWin ? hostWin.s(4) : 4
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: I18n.textAlignment
                text: section
                font.family: ThemeBackend.fontFamily
                font.weight: Font.Bold
                font.pixelSize: hostWin ? hostWin.s(10.5) : 10.5
                color: ThemeBackend.subtext0
                opacity: 0.85
            }
        }

        add: Transition {
            NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 250; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 0.96; to: 1.0; duration: 270; easing.type: Easing.OutCubic }
        }

        remove: Transition {
            NumberAnimation { property: "opacity"; to: 0.0; duration: 170; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; to: 0.96; duration: 170; easing.type: Easing.OutCubic }
        }

        displaced: null

        onContentYChanged: {
            if (contentY < 0 && !moving && !flicking) {
                contentY = 0;
            }
            let searchTxt = listRoot.searchInputItem ? listRoot.searchInputItem.text.trim() : "";
            if (hostWin && hostWin.hasMoreClips && !listRoot.fetcherRunning && searchTxt.length === 0) {
                if (contentY + height >= contentHeight - hostWin.s(450)) {
                    hostWin.fetchNextClipPage();
                }
            }
        }

        ScrollBar.vertical: ScrollBar {
            active: clipList.moving || clipList.movingVertically
            width: hostWin ? hostWin.s(4) : 4
            policy: ScrollBar.AsNeeded
            contentItem: Rectangle { implicitWidth: hostWin ? hostWin.s(4) : 4; radius: hostWin ? hostWin.s(2) : 2; color: ThemeBackend.surface2 }
        }

        delegate: ClipboardCardDelegate {
            hostWin: listRoot.hostWin
            listView: clipList
            dragCoordItem: listRoot.dragCoordItem
            itemIndex: index
            clipIdString: (typeof model !== "undefined" && model && model.id !== undefined) ? model.id.toString() : ((listRoot.clipModel && listRoot.clipModel.get(index)) ? listRoot.clipModel.get(index).id.toString() : "")
            clipContent: (typeof model !== "undefined" && model && model.content) ? model.content : ""
            clipType: (typeof model !== "undefined" && model && model.type) ? model.type : "text"
            clipPinned: (typeof model !== "undefined" && model) ? Boolean(model.pinned) : false
        }
    }
}
