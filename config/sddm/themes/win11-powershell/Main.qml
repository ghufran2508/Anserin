import QtQuick
import QtQuick.Layouts

// Anserin PowerShell: an SDDM theme in the style of a Windows desktop, over a mountain photo (assets/wallpaper.jpg, the
// same Unsplash photo as src/assets/wallpapers/anserin-teal-peaks.jpg) with our own icons (assets/icons/, drawn by
// dev/tools/make-sddm-powershell-assets.py). The desktop icons, taskbar and tray are pictures only; the console
// window (Win11PowerShell.qml) signs in, and the taskbar's terminal button hides / shows it. No startup sound.
Rectangle {
    id: root
    width: 1540
    height: 840
    color: "#000000"

    property string clockStr: "20:15"
    property string dateStr: "27/11/2026"

    function updateClock() {
        var d = new Date();
        clockStr = String(d.getHours()).padStart(2, "0") + ":" + String(d.getMinutes()).padStart(2, "0");
        dateStr  = String(d.getDate()).padStart(2, "0") + "/" + String(d.getMonth() + 1).padStart(2, "0") + "/" + d.getFullYear();
    }

    Component.onCompleted: updateClock()
    Timer { interval: 10000; running: true; repeat: true; onTriggered: root.updateClock() }

    // ── 1. The wallpaper: a mountain photo ──
    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl((typeof config !== "undefined" && config.Background) ? config.Background : "assets/wallpaper.jpg")
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }

    // ── 2. Windows-style Desktop Icons (Top-Left Grid — Pure Mockup, Non-Clickable) ──
    Column {
        x: 16; y: 16
        spacing: 14

        Repeater {
            model: [
                { lbl: "This PC",     src: "assets/icons/thispc.png" },
                { lbl: "Recycle Bin", src: "assets/icons/bin0.png"   },
                { lbl: (psLogin.accountList && psLogin.accountList.length > 0) ? psLogin.accountList[psLogin.accountIdx] : "User", src: "assets/icons/user.png" },
                { lbl: "Network",     src: "assets/icons/net.png"    }
            ]
            Column {
                width: 78; spacing: 4
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    source: Qt.resolvedUrl(modelData.src)
                    width: 44; height: 44
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData.lbl
                    font.family: "Segoe UI, Noto Sans, sans-serif"
                    font.pixelSize: 11
                    color: "#ffffff"
                    style: Text.Outline
                    styleColor: Qt.rgba(0, 0, 0, 0.78)
                }
            }
        }
    }

    // ── 3. Always-Open Windows PowerShell Login Window (Minimizable to Taskbar) ──
    Win11PowerShell {
        id: psLogin
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -24
        z: 20

        onRequestMinimize: minimized = true
    }

    // ── 4. Windows-style Centered Frosted Acrylic Taskbar (48px) ──
    Rectangle {
        id: taskbar
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        height: 48
        color: Qt.rgba(0.11, 0.13, 0.17, 0.88)
        z: 40

        // Crisp 1px top Fluent glass edge
        Rectangle { anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right; height: 1; color: Qt.rgba(1, 1, 1, 0.10) }

        // Left: Windows-style Weather Widget (Mockup)
        Row {
            anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter; spacing: 9
            Image { source: Qt.resolvedUrl("assets/icons/weather.png"); width: 24; height: 24; smooth: true; anchors.verticalCenter: parent.verticalCenter }
            Column {
                anchors.verticalCenter: parent.verticalCenter; spacing: 0
                Text { text: "31°C"; font.family: "Segoe UI, Noto Sans, sans-serif"; font.pixelSize: 11; font.weight: Font.DemiBold; color: "#f3f6fc" }
                Text { text: "Mostly sunny"; font.family: "Segoe UI, Noto Sans, sans-serif"; font.pixelSize: 10; color: "#b6c0cf" }
            }
        }

        // Center: Windows-style Taskbar Icons (Start + Search + Explorer + Edge + Store + ACTIVE PowerShell)
        Row {
            anchors.centerIn: parent
            spacing: 6

            // Start Logo
            Item {
                width: 40; height: 40
                Image { anchors.centerIn: parent; source: Qt.resolvedUrl("assets/icons/start.png"); width: 24; height: 24; smooth: true }
            }

            // Windows-style Search Pill
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 176; height: 32; radius: 16
                color: Qt.rgba(1, 1, 1, 0.08)
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.12)
                Row {
                    anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.leftMargin: 11; spacing: 8
                    Image { source: Qt.resolvedUrl("assets/icons/search.png"); width: 15; height: 15; smooth: true; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "Search"; font.family: "Segoe UI, Noto Sans, sans-serif"; font.pixelSize: 12; color: "#cfd6e3"; anchors.verticalCenter: parent.verticalCenter }
                }
            }

            // File Explorer (Mockup)
            Item {
                width: 40; height: 40
                Image { anchors.centerIn: parent; source: Qt.resolvedUrl("assets/icons/explorer.png"); width: 25; height: 25; smooth: true }
            }

            // Browser (Mockup)
            Item {
                width: 40; height: 40
                Image { anchors.centerIn: parent; source: Qt.resolvedUrl("assets/icons/browser.png"); width: 25; height: 25; smooth: true }
            }

            // Store (Mockup)
            Item {
                width: 40; height: 40
                Image { anchors.centerIn: parent; source: Qt.resolvedUrl("assets/icons/store.png"); width: 24; height: 24; smooth: true }
            }

            // ACTIVE Windows PowerShell / Terminal Button (ONLY functional taskbar app: minimizes / restores PowerShell)
            Rectangle {
                width: 40; height: 40; radius: 6
                color: psBtnMa.containsMouse
                    ? Qt.rgba(1, 1, 1, 0.14)
                    : (!psLogin.minimized ? Qt.rgba(1, 1, 1, 0.09) : "transparent")
                border.width: !psLogin.minimized ? 1 : 0
                border.color: Qt.rgba(1, 1, 1, 0.09)

                Image {
                    anchors.centerIn: parent
                    source: Qt.resolvedUrl("assets/icons/terminal.png")
                    width: 24; height: 24; smooth: true
                }
                // Windows-style Fluent active underline pill
                Rectangle {
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 1; anchors.horizontalCenter: parent.horizontalCenter
                    width: !psLogin.minimized ? 16 : 6
                    Behavior on width { SpringAnimation { spring: 10; damping: 0.55 } }
                    height: 3; radius: 1.5
                    color: !psLogin.minimized ? "#60cdff" : "#8b98ad"
                }

                MouseArea {
                    id: psBtnMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: psLogin.minimized = !psLogin.minimized
                }
            }
        }

        // Right: Windows-style System Tray (Mockup + Live Clock)
        Row {
            anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; spacing: 11

            Text { text: "⌃"; font.pixelSize: 13; color: "#cfd6e3"; anchors.verticalCenter: parent.verticalCenter }
            Text { text: "ENG"; font.family: "Segoe UI, Noto Sans, sans-serif"; font.pixelSize: 11; color: "#eef2f8"; anchors.verticalCenter: parent.verticalCenter }

            Row {
                anchors.verticalCenter: parent.verticalCenter; spacing: 9
                Image { source: Qt.resolvedUrl("assets/icons/wifi.png"); width: 15; height: 15; smooth: true; opacity: 0.92; anchors.verticalCenter: parent.verticalCenter }
                Image { source: Qt.resolvedUrl("assets/icons/audio3.png"); width: 15; height: 15; smooth: true; opacity: 0.92; anchors.verticalCenter: parent.verticalCenter }
                Image { source: Qt.resolvedUrl("assets/icons/battery.png"); width: 16; height: 16; smooth: true; opacity: 0.92; anchors.verticalCenter: parent.verticalCenter }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter; spacing: 0
                Text { anchors.right: parent.right; text: root.clockStr; font.family: "Segoe UI, Noto Sans, sans-serif"; font.pixelSize: 11; color: "#f3f6fc" }
                Text { anchors.right: parent.right; text: root.dateStr;  font.family: "Segoe UI, Noto Sans, sans-serif"; font.pixelSize: 10; color: "#cfd6e3" }
            }
        }
    }
}
