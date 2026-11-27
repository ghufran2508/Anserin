import QtQuick
import QtQuick.Layouts

// 100% Authentic Windows 11 PowerShell Console (Pure Text-Mode TUI — ZERO GUI boxes inside terminal!)
// Connected to real SDDM userModel, sessionModel, sddm.login(), and sddm power actions.
Rectangle {
    id: psWin

    property bool minimized: false
    property bool loggingIn: false
    property bool powerTriggered: false

    // 5 TUI Rows:
    //  0: account            : < user >
    //  1: Wayland            : < hyprland >
    //  2: auto login anserin : < yes >
    //  3: password           : ****
    //  4: power              : < shut down >
    property int focusRow: 3
    property int accountIdx: 0
    property int sessionIdx: 0
    property int autoLoginIdx: (typeof config !== "undefined" && config.AutoLoginAnserin === "no") ? 1 : 0
    property int powerIdx: 0
    property string passwordText: ""
    property string statusErr: ""
    property string powerExecMsg: ""

    property var accountList: ["user"]
    property var sessionList: [{ name: "hyprland", modelIndex: 0, isAnserin: false }]
    property var anserinSession: null
    property var nonAnserinHyprSession: null
    readonly property var autoLogins: ["yes", "no"]
    readonly property var powerOpts:  ["shut down", "reboot", "suspend", "hibernate"]

    // 3-Second Authentic PowerShell Boot Script Animation
    property real bootElapsed: 0.0
    property int bootPct: 0
    property var bootLines: []

    signal requestMinimize()

    readonly property string monoFont: "Cascadia Mono, Consolas, JetBrainsMono Nerd Font Mono, monospace"
    readonly property color psBlue: "#012456" // Iconic authentic Windows PowerShell deep cobalt blue!

    width: 780
    height: 468
    radius: 8
    color: psBlue
    border.width: 1
    border.color: Qt.rgba(0.65, 0.78, 1.0, 0.24)
    clip: true

    // Smooth Win11 Minimize-to-Taskbar spring
    property real visP: minimized ? 0.0 : 1.0
    Behavior on visP { SpringAnimation { spring: 8.5; damping: 0.64 } }
    scale: 0.45 + 0.55 * visP
    opacity: visP
    visible: visP > 0.01

    function loadRealSddmModels() {
        var users = [];
        if (typeof userModel !== "undefined" && userModel && userModel.count > 0) {
            for (var i = 0; i < userModel.count; i++) {
                var idx = userModel.index(i, 0);
                var name = userModel.data(idx, Qt.UserRole + 1) || userModel.data(idx, 0);
                if (name && String(name).length > 0) users.push(String(name));
            }
        }
        if (users.length === 0) users = ["user"];
        accountList = users;
        var lastU = (typeof userModel !== "undefined" && userModel && userModel.lastUser) ? String(userModel.lastUser) : "";
        var uPos = users.indexOf(lastU);
        accountIdx = uPos >= 0 ? uPos : 0;

        var sess = [];
        var foundAnserin = null;
        var foundPlainHypr = null;
        if (typeof sessionModel !== "undefined" && sessionModel && sessionModel.count > 0) {
            for (var j = 0; j < sessionModel.count; j++) {
                var sIdx = sessionModel.index(j, 0);
                var sFile = String(sessionModel.data(sIdx, Qt.UserRole + 1) || "");
                var sName = sessionModel.data(sIdx, Qt.UserRole + 4) || sessionModel.data(sIdx, Qt.DisplayRole) || sessionModel.data(sIdx, 0);
                if (sName) {
                    var sFileLow = sFile.toLowerCase();
                    var sNameLow = String(sName).toLowerCase();
                    var isAns = sFileLow.indexOf("anserin-hyprland") !== -1 || sNameLow.indexOf("anserin") !== -1;
                    var entry = { name: String(sName), file: sFile, modelIndex: j, isAnserin: isAns };
                    sess.push(entry);
                    if (isAns && !foundAnserin) foundAnserin = entry;
                    else if (!isAns && (sFileLow.indexOf("hyprland") !== -1 || sNameLow.indexOf("hyprland") !== -1) && !foundPlainHypr) {
                        foundPlainHypr = entry;
                    }
                }
            }
        }
        if (sess.length === 0) sess = [{ name: "hyprland", file: "", modelIndex: 0, isAnserin: false }];
        sessionList = sess;
        anserinSession = foundAnserin;
        nonAnserinHyprSession = foundPlainHypr;
        var hyprPos = -1;
        for (var k = 0; k < sess.length; k++) {
            if (!sess[k].isAnserin && sess[k].name.toLowerCase().indexOf("hyprland") !== -1) { hyprPos = k; break; }
        }
        if (hyprPos < 0) {
            for (var m = 0; m < sess.length; m++) {
                if (sess[m].name.toLowerCase().indexOf("hyprland") !== -1) { hyprPos = m; break; }
            }
        }
        if (hyprPos >= 0) sessionIdx = hyprPos;
        else if (typeof sessionModel !== "undefined" && sessionModel && sessionModel.lastIndex >= 0 && sessionModel.lastIndex < sess.length) {
            sessionIdx = sessionModel.lastIndex;
        } else sessionIdx = 0;
    }

    function resolvedSession() {
        var chosen = sessionList[sessionIdx] || { name: "hyprland", modelIndex: 0, isAnserin: false };
        if (autoLoginIdx === 0) {
            return anserinSession ? anserinSession : chosen;
        }
        if (chosen.isAnserin) {
            if (nonAnserinHyprSession) return nonAnserinHyprSession;
            for (var i = 0; i < sessionList.length; i++) {
                if (!sessionList[i].isAnserin) return sessionList[i];
            }
        }
        return chosen;
    }

    Component.onCompleted: {
        loadRealSddmModels();
        keyCatcher.forceActiveFocus();
    }

    Connections {
        target: typeof sddm !== "undefined" ? sddm : null
        ignoreUnknownSignals: true
        function onLoginFailed() {
            bootTimer.stop();
            psWin.loggingIn = false;
            psWin.passwordText = "";
            psWin.focusRow = 3;
            psWin.statusErr = "Invoke-AnserinLogin : Authentication failed for user '" + (psWin.accountList[psWin.accountIdx] || "user") + "'.\n    + CategoryInfo          : PermissionDenied (SDDM:String)";
            keyCatcher.forceActiveFocus();
        }
    }

    function resetSession() {
        loggingIn = false;
        powerTriggered = false;
        bootElapsed = 0;
        bootPct = 0;
        bootLines = [];
        powerExecMsg = "";
        statusErr = "";
        passwordText = "";
        focusRow = 3;
        bootTimer.stop();
        powerResetTimer.stop();
        keyCatcher.forceActiveFocus();
    }

    function stepRow(row, delta) {
        if (loggingIn || powerTriggered) return;
        statusErr = "";
        powerExecMsg = "";
        if (row === 0) accountIdx = (accountIdx + delta + accountList.length) % accountList.length;
        else if (row === 1) sessionIdx = (sessionIdx + delta + sessionList.length) % sessionList.length;
        else if (row === 2) autoLoginIdx = (autoLoginIdx + delta + autoLogins.length) % autoLogins.length;
        else if (row === 4) powerIdx = (powerIdx + delta + powerOpts.length) % powerOpts.length;
    }

    function triggerLogin() {
        if (passwordText.length === 0) {
            statusErr = "Invoke-AnserinLogin : Password cannot be empty.\n+ CategoryInfo          : InvalidArgument: (password:SecureString) []";
            return;
        }
        statusErr = "";
        powerExecMsg = "";
        loggingIn = true;
        bootElapsed = 0;
        bootPct = 0;
        var user = accountList[accountIdx] || "user";
        var sessObj = resolvedSession();
        var sess = sessObj.name;
        bootLines = [
            "PS C:\\Users\\" + user + "> Start-AnserinDesktop -Account '" + user + "' -Session '" + sess + "'"
        ];
        bootTimer.restart();
    }

    function triggerPowerAction() {
        var act = powerOpts[powerIdx];
        var cmdMap = {
            "shut down": "Request-PowerState -Action PowerOff",
            "reboot":    "Request-PowerState -Action Reboot",
            "suspend":   "Request-PowerState -Action Suspend",
            "hibernate": "Request-PowerState -Action Hibernate"
        };
        powerTriggered = true;
        powerExecMsg = "PS C:\\Users\\Anserin> " + (cmdMap[act] || act) + "\nVERBOSE: Sending SDDM power request '" + act + "'...";
        if (typeof sddm !== "undefined" && sddm) {
            if (act === "shut down" && sddm.canPowerOff) sddm.powerOff();
            else if (act === "reboot" && sddm.canReboot) sddm.reboot();
            else if (act === "suspend" && sddm.canSuspend) sddm.suspend();
            else if (act === "hibernate" && sddm.canHibernate) sddm.hibernate();
        }
        powerResetTimer.restart();
    }

    Timer {
        id: powerResetTimer; interval: 2200; repeat: false
        onTriggered: { psWin.powerTriggered = false; psWin.powerExecMsg = ""; keyCatcher.forceActiveFocus(); }
    }

    // Authentic 3.0-Second PowerShell Launch Script Animation -> fires real sddm.login()!
    Timer {
        id: bootTimer; interval: 55; repeat: true
        onTriggered: {
            psWin.bootElapsed += 0.055;
            var t = psWin.bootElapsed;
            var user = psWin.accountList[psWin.accountIdx] || "user";
            var sessObj = psWin.resolvedSession();
            var sess = sessObj.name;
            psWin.bootPct = Math.min(100, Math.round((t / 2.75) * 100));

            // 100% safe, transparent graphical session startup messages (zero risky commands!)
            var lines = [
                "PS C:\\Users\\" + user + "> Start-AnserinDesktop -Account '" + user + "' -Session '" + sess + "'"
            ];
            if (t >= 0.25) lines.push("VERBOSE: Checking session profile for '" + user + "'...");
            if (t >= 0.65) lines.push("VERBOSE: Preparing Wayland graphical environment (" + sess + ")...");
            if (t >= 1.10) lines.push("VERBOSE: Loading Anserin desktop shell & display services...");
            if (t >= 1.65) lines.push("VERBOSE: Applying saved wallpaper and theme palette...");
            if (t >= 2.20) lines.push("VERBOSE: Workspace layout ready. Handing off to desktop...");
            if (t >= 2.70) lines.push("Ready. Opening Anserin Shell for '" + user + "'...");
            psWin.bootLines = lines;

            if (t >= 3.02) {
                bootTimer.stop();
                if (typeof sddm !== "undefined" && sddm && typeof sddm.login === "function") {
                    sddm.login(user, psWin.passwordText, sessObj.modelIndex);
                }
            }
        }
    }

    property bool cursorOn: true
    Timer { interval: 520; running: !psWin.minimized && !psWin.loggingIn; repeat: true; onTriggered: psWin.cursorOn = !psWin.cursorOn }

    function confirmRow() {
        if (loggingIn || powerTriggered) return;
        if (focusRow === 4) triggerPowerAction();
        else triggerLogin();
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: !psWin.minimized

        Keys.onUpPressed:    { if (!psWin.loggingIn && !psWin.powerTriggered) psWin.focusRow = (psWin.focusRow + 4) % 5; }
        Keys.onDownPressed:  { if (!psWin.loggingIn && !psWin.powerTriggered) psWin.focusRow = (psWin.focusRow + 1) % 5; }
        Keys.onLeftPressed:  psWin.stepRow(psWin.focusRow, -1)
        Keys.onRightPressed: psWin.stepRow(psWin.focusRow, 1)
        Keys.onReturnPressed: psWin.confirmRow()
        Keys.onEnterPressed: psWin.confirmRow()
        Keys.onPressed: function(ev) {
            if (psWin.loggingIn || psWin.powerTriggered) return;
            if (ev.key === Qt.Key_Backspace) {
                if (psWin.focusRow === 3 && psWin.passwordText.length > 0) {
                    psWin.passwordText = psWin.passwordText.slice(0, -1);
                }
                ev.accepted = true;
                return;
            }
            if (ev.text && ev.text.length === 1 && ev.text.charCodeAt(0) >= 32) {
                if (psWin.focusRow !== 3) psWin.focusRow = 3;
                if (psWin.passwordText.length < 32) psWin.passwordText += ev.text;
                psWin.statusErr = "";
                ev.accepted = true;
            }
        }
    }

    MouseArea { anchors.fill: parent; z: -1; onPressed: keyCatcher.forceActiveFocus() }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ── 1. 100% Authentic Windows 11 Terminal Title Bar & Tab Strip (40px) ──
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            color: "#1e1e1e"

            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 8; spacing: 0

                // Active PowerShell Tab (seamlessly connects into #012456 blue console!)
                Rectangle {
                    Layout.alignment: Qt.AlignBottom
                    width: 232; height: 32
                    topLeftRadius: 8; topRightRadius: 8
                    color: psWin.psBlue
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 11; anchors.rightMargin: 10; spacing: 8
                        // Authentic Blue PowerShell Shell Icon
                        Rectangle {
                            width: 16; height: 14; radius: 2
                            color: "#2b73d8"; border.width: 1; border.color: "#7bb4ff"
                            Text { anchors.centerIn: parent; text: ">_"; font.family: "monospace"; font.pixelSize: 7; font.weight: Font.Bold; color: "#ffffff" }
                        }
                        Text { text: "Windows PowerShell"; font.family: "Segoe UI, Noto Sans, sans-serif"; font.pixelSize: 12; color: "#ffffff"; Layout.fillWidth: true; elide: Text.ElideRight }
                        Text { text: "×"; font.pixelSize: 14; color: "#8aa4cc" }
                    }
                }

                // Authentic Win11 Terminal "+ | ⌄" split new-tab button (mockup)
                Row {
                    Layout.leftMargin: 8; Layout.alignment: Qt.AlignVCenter; spacing: 10
                    Text { text: "+"; font.pixelSize: 16; color: "#c8c8c8" }
                    Text { text: "⌄"; font.pixelSize: 12; color: "#9e9e9e"; anchors.verticalCenter: parent.verticalCenter }
                }

                Item { Layout.fillWidth: true }

                // Win11 Caption Buttons (Minimize works; Maximize/Close muted mockup)
                Rectangle {
                    width: 46; height: 40
                    color: minMa.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : "transparent"
                    Text { anchors.centerIn: parent; text: "─"; font.pixelSize: 10; color: "#ffffff" }
                    MouseArea {
                        id: minMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: psWin.requestMinimize()
                    }
                }
                Rectangle { width: 46; height: 40; color: "transparent"; Text { anchors.centerIn: parent; text: "□"; font.pixelSize: 12; color: "#6e6e6e" } }
                Rectangle { width: 46; height: 40; color: "transparent"; Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 11; color: "#6e6e6e" } }
            }
        }

        // ── 2. Authentic #012456 Windows PowerShell Pure Console Body ──
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: psWin.psBlue

            // Authentic thin Windows Terminal right scrollbar track
            Rectangle {
                anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.right: parent.right
                width: 12; color: Qt.rgba(0, 0, 0, 0.16)
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 4; width: 6; height: 96; radius: 3
                    color: Qt.rgba(1, 1, 1, 0.24)
                }
            }

            Column {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 22
                anchors.topMargin: 10
                anchors.bottomMargin: 12
                spacing: 0

                // Authentic PowerShell Copyright Banner (verbatim Microsoft Windows PowerShell look!)
                Text { text: "Windows PowerShell"; font.family: psWin.monoFont; font.pixelSize: 14; color: "#eeedf0" }
                Text { text: "Copyright (C) Microsoft Corporation. All rights reserved."; font.family: psWin.monoFont; font.pixelSize: 14; color: "#eeedf0" }
                Text { text: " "; font.family: psWin.monoFont; font.pixelSize: 10 }
                Text { text: "Install the latest PowerShell for new features and improvements! https://aka.ms/PSWindows"; font.family: psWin.monoFont; font.pixelSize: 13; color: "#eeedf0" }
                Text { text: " "; font.family: psWin.monoFont; font.pixelSize: 12 }

                // ── A. PURE TEXT-MODE POWERSHELL LOGIN TUI (ZERO GUI BOXES!) ──
                Column {
                    width: parent.width
                    visible: !psWin.loggingIn
                    spacing: 2

                    // Authentic PowerShell Prompt Line (white path + yellow command!)
                    Row {
                        Text { text: "PS C:\\Users\\" + (psWin.accountList[psWin.accountIdx] || "user") + "> "; font.family: psWin.monoFont; font.pixelSize: 14; color: "#eeedf0" }
                        Text { text: ".\\Anserin-Login.ps1"; font.family: psWin.monoFont; font.pixelSize: 14; color: "#f9f1a5" }
                    }

                    Text { text: " "; font.family: psWin.monoFont; font.pixelSize: 8 }

                    // 5 Pure Monospace Terminal Rows (Inverted classic console highlight on active row!)
                    Repeater {
                        model: [
                            { row: 0, key: "account            : ", val: psWin.accountList[psWin.accountIdx] || "user", isPass: false, isPower: false },
                            { row: 1, key: "Wayland            : ", val: psWin.sessionList[psWin.sessionIdx] ? psWin.sessionList[psWin.sessionIdx].name : "hyprland", isPass: false, isPower: false },
                            { row: 2, key: "auto login anserin : ", val: psWin.autoLogins[psWin.autoLoginIdx], isPass: false, isPower: false },
                            { row: 3, key: "password           : ", val: "*".repeat(psWin.passwordText.length), isPass: true, isPower: false },
                            { row: 4, key: "power              : ", val: psWin.powerOpts[psWin.powerIdx], isPass: false, isPower: true }
                        ]
                        Rectangle {
                            readonly property bool focused: psWin.focusRow === modelData.row
                            width: parent.width
                            height: 26
                            // Authentic terminal row highlight (sharp 0px radius classic console selection!)
                            color: focused ? "#0a3b7c" : "transparent"

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left; anchors.leftMargin: 2
                                spacing: 0

                                Text {
                                    text: focused ? "> " : "  "
                                    font.family: psWin.monoFont; font.pixelSize: 14; font.weight: Font.Bold
                                    color: modelData.isPower ? "#ff8080" : "#f9f1a5"
                                }

                                Text {
                                    text: modelData.key
                                    font.family: psWin.monoFont; font.pixelSize: 14
                                    color: focused ? "#ffffff" : "#d6dce6"
                                }

                                // Pure Text `< value >` selector (invisible click hitboxes on `<` and `>`!)
                                Row {
                                    visible: !modelData.isPass
                                    spacing: 0

                                    Text {
                                        text: "< "
                                        font.family: psWin.monoFont; font.pixelSize: 14
                                        font.weight: focused ? Font.Bold : Font.Normal
                                        color: focused ? "#61d6d6" : "#8aa8d6"
                                        MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: { psWin.focusRow = modelData.row; psWin.stepRow(modelData.row, -1); keyCatcher.forceActiveFocus(); } }
                                    }

                                    Text {
                                        text: modelData.val
                                        font.family: psWin.monoFont; font.pixelSize: 14
                                        font.weight: focused ? Font.Bold : Font.Normal
                                        color: modelData.isPower
                                            ? (focused ? "#ff9b8a" : "#e8a090")
                                            : (focused ? "#ffffff" : "#eeedf0")
                                    }

                                    Text {
                                        text: " >"
                                        font.family: psWin.monoFont; font.pixelSize: 14
                                        font.weight: focused ? Font.Bold : Font.Normal
                                        color: focused ? "#61d6d6" : "#8aa8d6"
                                        MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: { psWin.focusRow = modelData.row; psWin.stepRow(modelData.row, 1); keyCatcher.forceActiveFocus(); } }
                                    }

                                    Text {
                                        visible: modelData.isPower && focused
                                        text: "   [Press Enter to execute]"
                                        font.family: psWin.monoFont; font.pixelSize: 12
                                        color: "#f9f1a5"
                                        anchors.verticalCenter: parent.verticalCenter
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: psWin.triggerPowerAction() }
                                    }
                                }

                                // Pure Text Password input (`****` + authentic white/cyan console block cursor!)
                                Row {
                                    visible: modelData.isPass
                                    spacing: 0
                                    Text {
                                        text: modelData.val
                                        font.family: psWin.monoFont; font.pixelSize: 14
                                        color: "#ffffff"
                                    }
                                    Rectangle {
                                        visible: focused && psWin.cursorOn
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 8; height: 16
                                        color: "#eeedf0"
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent; z: -1; cursorShape: Qt.IBeamCursor
                                onClicked: { psWin.focusRow = modelData.row; keyCatcher.forceActiveFocus(); }
                            }
                        }
                    }

                    Text { text: " "; font.family: psWin.monoFont; font.pixelSize: 10 }

                    // Subtle authentic PowerShell key hint at bottom
                    Text {
                        visible: psWin.statusErr === "" && psWin.powerExecMsg === ""
                        text: "# [Up/Down] Move  [Left/Right] Cycle < >  [Enter] Login or Run Power"
                        font.family: psWin.monoFont; font.pixelSize: 12
                        color: "#3b9c5c" // Authentic PowerShell green comment syntax color!
                    }

                    // Authentic PowerShell Red Error OR Yellow VERBOSE Output
                    Text {
                        width: parent.width
                        visible: psWin.statusErr !== "" || psWin.powerExecMsg !== ""
                        text: psWin.powerExecMsg !== "" ? psWin.powerExecMsg : psWin.statusErr
                        wrapMode: Text.WordWrap
                        font.family: psWin.monoFont; font.pixelSize: 12
                        color: psWin.powerExecMsg !== "" ? "#f9f1a5" : "#e74856"
                    }
                }

                // ── B. AUTHENTIC 3-SECOND POWERSHELL BOOT SCRIPT + WRITE-PROGRESS BANNER ──
                Column {
                    width: parent.width
                    visible: psWin.loggingIn
                    spacing: 4

                    // Authentic Classic PowerShell Write-Progress Box (DarkCyan/Teal background + Yellow ooooo bar!)
                    Rectangle {
                        width: parent.width
                        height: 62
                        color: "#006374" // Iconic PowerShell Write-Progress DarkCyan block!
                        Column {
                            anchors.fill: parent; anchors.margins: 6; spacing: 2
                            Text {
                                text: "Initializing Anserin Wayland Shell"
                                font.family: psWin.monoFont; font.pixelSize: 13; font.weight: Font.Bold; color: "#f9f1a5"
                            }
                            Text {
                                text: "   Starting session (" + psWin.bootPct + "%)..."
                                font.family: psWin.monoFont; font.pixelSize: 12; color: "#eeedf0"
                            }
                            Text {
                                readonly property int filled: Math.round(psWin.bootPct / 2.5)
                                text: "   [" + "o".repeat(filled) + " ".repeat(Math.max(0, 40 - filled)) + "]"
                                font.family: psWin.monoFont; font.pixelSize: 12; font.weight: Font.Bold; color: "#f9f1a5"
                            }
                        }
                    }

                    Text { text: " "; font.family: psWin.monoFont; font.pixelSize: 4 }

                    Repeater {
                        model: psWin.bootLines
                        Text {
                            width: parent.width
                            text: modelData
                            wrapMode: Text.WordWrap
                            font.family: psWin.monoFont; font.pixelSize: 13
                            color: modelData.indexOf("PS ") === 0 ? "#eeedf0"
                                 : (modelData.indexOf("VERBOSE:") === 0 ? "#f9f1a5" : "#61d6d6")
                        }
                    }
                }
            }
        }
    }
}
