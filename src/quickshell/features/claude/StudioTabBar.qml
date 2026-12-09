pragma ComponentBehavior: Bound
import QtQuick
import "StudioTheme.js" as Th

// The Studio's tab bar: the sessions' terminals (AgentTabs), the opened files, "+" for one more session, and Fold.
// More tabs than fit scroll sideways (wheel); the selected one is kept in view.
Rectangle {
    id: bar
    property string agent: "claude"         // colours (StudioTheme.js)
    required property var store
    property var openTabs: []               // the opened files
    property string activeTabId: "terminal" // "terminal" | <file.id>

    signal sessionSelected(int key)
    signal sessionClosed(int key)
    signal sessionAdded()
    signal selectTab(string tabId)
    signal closeTab(string tabId)
    signal foldRequested()

    color: Th.c(bar.agent, "#110E0C")

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        color: Th.c(bar.agent, "#1AFFFFFF")
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Th.c(bar.agent, "#22FFFFFF")
    }

    Flickable {
        id: flick
        x: 10
        width: Math.min(tabRow.width, bar.width - x - plus.width - foldBtn.width - 34)
        height: parent.height
        contentWidth: tabRow.width
        clip: true
        interactive: contentWidth > width
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.HorizontalFlick

        function show(item) {
            if (!item) return;
            const most = Math.max(0, tabRow.width - width);
            contentX = Math.max(0, Math.min(most, Math.max(item.x + item.width - width, Math.min(contentX, item.x))));
        }
        // after the row is laid out with the new tab in it
        property Item wanted: null
        function bring(item) { wanted = item; bringTimer.restart(); }
        Timer { id: bringTimer; interval: 60; onTriggered: { flick.show(flick.wanted); flick.wanted = null; } }
        onContentWidthChanged: contentX = Math.max(0, Math.min(contentX, contentWidth - width))

        Row {
            id: tabRow
            height: flick.height
            spacing: 4

            Repeater {
                model: bar.store.tabs.open
                delegate: StudioTab {
                    id: sTab
                    required property var modelData
                    agent: bar.agent
                    height: tabRow.height
                    selected: bar.activeTabId === "terminal" && bar.store.session === modelData
                    mark: "❯_"
                    markColor: selected ? Th.c(bar.agent, "#E2774A") : Th.c(bar.agent, "#8E8379")
                    label: bar.store.tabs.open.length > 1 ? "Terminal " + modelData.number : "Terminal"
                    status: modelData.needsAttention ? "attention" : (modelData.agentRunning ? "running" : "")
                    closable: bar.store.tabs.open.length > 1
                    askClose: modelData.agentRunning || modelData.needsAttention
                    onClicked: bar.sessionSelected(modelData.key)
                    onCloseRequested: bar.sessionClosed(modelData.key)
                    onSelectedChanged: if (selected) flick.bring(sTab)
                    Component.onCompleted: if (selected) flick.bring(sTab)
                }
            }
            Repeater {
                model: bar.openTabs
                delegate: StudioTab {
                    id: fTab
                    required property var modelData
                    agent: bar.agent
                    height: tabRow.height
                    selected: bar.activeTabId === modelData.id
                    mark: modelData.badge
                    markColor: modelData.badge === "A" ? Th.c(bar.agent, "#7DD18A") : (modelData.badge === "M" ? Th.c(bar.agent, "#F0A472") : Th.c(bar.agent, "#8E8379"))
                    label: modelData.name
                    closable: true
                    onClicked: bar.selectTab(modelData.id)
                    onCloseRequested: bar.closeTab(modelData.id)
                    onSelectedChanged: if (selected) flick.bring(fTab)
                    Component.onCompleted: if (selected) flick.bring(fTab)
                }
            }
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: function(ev) {
                const d = ev.angleDelta.y !== 0 ? ev.angleDelta.y : ev.angleDelta.x;
                flick.contentX = Math.max(0, Math.min(Math.max(0, flick.contentWidth - flick.width), flick.contentX - d * 0.6));
            }
        }
    }

    // one more session, in the folder of the one that is open
    Rectangle {
        id: plus
        x: flick.x + flick.width + 6
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        height: 26
        radius: 8
        color: plusMa.containsMouse ? Th.c(bar.agent, "#28E2774A") : "transparent"
        Behavior on color { ColorAnimation { duration: 140 } }
        Rectangle { anchors.centerIn: parent; width: 11; height: 1.5; radius: 0.75; color: plusMa.containsMouse ? Th.c(bar.agent, "#FFAA7A") : Th.c(bar.agent, "#B5ABA0") }
        Rectangle { anchors.centerIn: parent; width: 1.5; height: 11; radius: 0.75; color: plusMa.containsMouse ? Th.c(bar.agent, "#FFAA7A") : Th.c(bar.agent, "#B5ABA0") }
        MouseArea {
            id: plusMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: bar.sessionAdded()
        }
    }

    // fold the panel into its corner dome (the sessions keep running)
    Rectangle {
        id: foldBtn
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: foldRow.implicitWidth + 20
        height: 26
        radius: 8
        color: foldMa.containsMouse ? Th.c(bar.agent, "#28E2774A") : Th.c(bar.agent, "#14FFFFFF")
        border.width: 1
        border.color: foldMa.containsMouse ? Th.c(bar.agent, "#68E2774A") : Th.c(bar.agent, "#22FFFFFF")
        Behavior on color { ColorAnimation { duration: 140 } }
        Row {
            id: foldRow
            anchors.centerIn: parent
            spacing: 6
            Text {
                text: "↙"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 12
                font.weight: Font.Bold
                color: foldMa.containsMouse ? Th.c(bar.agent, "#FFAA7A") : Th.c(bar.agent, "#E2774A")
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: "Fold"
                font.family: "Google Sans"
                font.pixelSize: 11
                font.weight: Font.Medium
                color: foldMa.containsMouse ? Th.c(bar.agent, "#FAF4EC") : Th.c(bar.agent, "#C9BEB3")
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        MouseArea {
            id: foldMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: bar.foldRequested()
        }
    }
}
