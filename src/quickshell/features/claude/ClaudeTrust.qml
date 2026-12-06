import QtQuick

// Answers "Yes, I trust this folder" when Claude Code asks it as a session starts in the home folder (StudioTerminals
// says when). The dialog starts on "No, exit", so it moves down and confirms only once Yes is really selected; a
// dialog that looks different is left for the user.
Item {
    id: trust
    visible: false
    required property var terminal           // ClaudeTerminal
    property bool wanted: false

    Connections {
        target: trust.terminal
        function onStartedChanged() {
            if (!trust.terminal.started || !trust.wanted) { poll.stop(); return; }
            poll.tries = 0;
            poll.movedAt = -10;
            poll.start();
        }
    }
    Timer {
        id: poll
        interval: 150
        repeat: true
        property int tries: 0
        property int movedAt: -10            // a key pressed before Claude reads them is lost: pressed again after 600 ms
        onTriggered: {
            if (++tries > 130 || !trust.wanted) { stop(); return; }       // ~20 s: Claude asked nothing
            if (!trust.terminal.shows("Enter to confirm")) return;
            if (trust.terminal.shows("❯ +([0-9]\\. *)?Yes, I trust this folder")) { trust.terminal.sendText("\r"); stop(); }
            else if (tries - movedAt >= 4 && trust.terminal.shows("❯ +([0-9]\\. *)?No, exit") && trust.terminal.shows("Yes, I trust this folder")) {
                movedAt = tries;
                trust.terminal.sendText("\x1b[B");
            }
        }
    }
}
