import QtQuick
import "."

// Titled ranked list section inside BubbleInfoPage.
Column {
    id: infoList
    property var pageRef
    property var shellRef
    property var list: null
    property bool big: false
    readonly property var rows: !list || (list.full && !big) ? [] : (big || !list.panel ? list.rows : list.rows.slice(0, list.panel))
    visible: rows.length > 0
    width: parent ? parent.width : 0
    spacing: 8
    Text { text: infoList.list ? infoList.list.title : ""; font.family: infoList.shellRef.fMono; font.pixelSize: 12; color: Qt.alpha(infoList.pageRef.fg, 0.62) }
    BubbleRankRows { pageRef: infoList.pageRef; shellRef: infoList.shellRef; rows: infoList.rows }
}
