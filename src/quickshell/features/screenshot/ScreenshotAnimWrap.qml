import QtQuick

Item {
    id: wrapRoot
    property var hostWin: null
    property bool isShown: false
    property real contentWidth: 0
    property real rightPadding: hostWin ? hostWin.s(6) : 6
    property real targetWidth: contentWidth + rightPadding

    width: isShown ? targetWidth : 0
    height: parent ? parent.height : 0
    opacity: isShown ? 1.0 : 0.0
    clip: true

    Behavior on width {
        enabled: hostWin ? (hostWin.animateChanges && !hostWin.isRefreezing) : false
        NumberAnimation { duration: 600; easing.type: Easing.OutExpo }
    }
    Behavior on opacity {
        enabled: hostWin ? (hostWin.animateChanges && !hostWin.isRefreezing) : false
        NumberAnimation { duration: 500; easing.type: Easing.OutExpo }
    }
    visible: width > 0

    default property alias content: internalWrapper.children
    Item {
        id: internalWrapper
        width: wrapRoot.contentWidth
        height: parent.height
    }
}
