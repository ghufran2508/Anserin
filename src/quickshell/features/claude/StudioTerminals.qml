pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "StudioTheme.js" as Th

// The sessions' real terminals (AgentTabs), one shown at a time, with a "Claude is waiting" banner.
Item {
    id: terms
    property string agent: "claude"         // "claude" | "antigravity": colours and names (StudioTheme.js)
    required property var store
    property var nav: null                  // StudioFolderNav
    property bool autoStart: false
    // the current tab's ClaudeTerminal
    property int made: 0                    // the terminals may be made after their tabs (the panel opens piece by piece)
    readonly property var current: {
        const s = made >= 0 ? store.session : null;
        for (let i = 0; s && i < rep.count; i++) {
            const it = rep.itemAt(i);
            if (it && it.key === s.key) return it;
        }
        return null;
    }

    Repeater {
        id: rep
        model: terms.store.tabs.model
        onItemAdded: terms.made++
        delegate: ClaudeTerminal {
            id: term
            required property int key
            property var session: null
            Component.onCompleted: session = terms.store.tabs.byKey(key)

            agent: terms.agent
            visible: session !== null && terms.store.session === session
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 8
            anchors.topMargin: 10
            anchors.bottomMargin: terms.store.needsAttention ? 58 : 10
            program: "env"
            args: session ? session.command : []
            workDir: session ? session.cwd : ""
            colorScheme: "AnserinClaude"
            autoStart: terms.autoStart && session !== null
            onStartedChanged: {
                if (!session) return;
                session.started = started;
                if (started && session.sessionStarted) session.sessionStarted();
            }
            onFinished: {
                if (session.sessionStopped) session.sessionStopped();
                if (session.closing) Qt.callLater(terms.store.tabs.remove, key);
                else if (terms.nav) terms.nav.sessionEnded(session);
            }

            // Claude never remembers that the home folder is trusted and asks each time: say yes there
            ClaudeTrust {
                terminal: term
                wanted: terms.agent === "claude" && term.workDir === terms.store.home
            }
        }
    }

    // Claude is waiting for an answer (a permission prompt, a question): point at the terminal
    Rectangle {
        visible: terms.store.needsAttention
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 12
        height: 38
        radius: 10
        color: Th.c(terms.agent, "#161210")
        border.width: 1
        border.color: Th.c(terms.agent, "#8CE2774A")

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 8
            Text {
                text: "●"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                color: Th.c(terms.agent, "#FFAA7A")
            }
            Text {
                Layout.fillWidth: true
                text: terms.store.attentionText !== "" ? terms.store.attentionText : Th.name(terms.agent) + " is waiting for you in the terminal"
                font.family: "Google Sans"
                font.pixelSize: 12
                color: Th.c(terms.agent, "#EFE6DC")
                elide: Text.ElideRight
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: if (terms.current) terms.current.focusTerminal()
        }
    }
}
