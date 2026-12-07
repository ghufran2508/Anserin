import QtQuick
import "../../"

// Page stack & on-demand FilePage host inside BlankPanel.
Item {
    id: pagesHost
    property var panelHost
    property alias fileLoader: fileLoader

    objectName: "blank-panel-page"
    opacity: panelHost.contentShown
    clip: true

    Item {
        id: holder
        width: parent.width
        height: parent.height
        visible: pagesHost.panelHost.fileT < 1
        opacity: 1 - pagesHost.panelHost.fileT
        transform: Translate { y: pagesHost.panelHost.s(24) * pagesHost.panelHost.fileT }

        Repeater {
            model: pagesHost.panelHost.order
            Loader {
                id: pageLoader
                required property string modelData
                required property int index
                readonly property bool inView: pagesHost.panelHost.pagesShown && Math.abs(index - pagesHost.panelHost.pagePos) < 1
                readonly property bool isCurrent: pagesHost.panelHost.pagesShown && pagesHost.panelHost.page === index
                readonly property string pageUrl: ({
                    music: "pages/MusicHostPage.qml",
                    weather: "pages/WeatherHostPage.qml",
                    network: "pages/NetworkHostPage.qml",
                    launcher: "pages/LauncherHostPage.qml",
                    timer: "pages/TimerHostPage.qml",
                    system: "pages/SystemPage.qml",
                    user: "pages/UserPage.qml",
                    wallpaper: "pages/WallpaperHostPage.qml",
                    calculator: "pages/CalculatorHostPage.qml"
                })[modelData] || ""
                width: parent.width
                height: parent.height
                y: (index - pagesHost.panelHost.pagePos) * parent.height
                asynchronous: true
                active: pagesHost.panelHost.built && (
                    index === pagesHost.panelHost.page
                    || (pagesHost.panelHost.pageSliding && index === pagesHost.panelHost.prevPage)
                    || !!pagesHost.panelHost.visitedPages[modelData]
                )
                visible: Math.abs(index - pagesHost.panelHost.pagePos) < 1

                function loadNow() {
                    if (!active || pageUrl === "") return;
                    const props = modelData === "wallpaper" ? { panel: pagesHost.panelHost } : {};
                    setSource(Qt.resolvedUrl(pageUrl), props);
                }
                Component.onCompleted: loadNow()
                onActiveChanged: loadNow()
                onLoaded: {
                    if (!item) return;
                    if ("panel" in item && modelData !== "wallpaper") item.panel = pagesHost.panelHost;
                    if ("screenName" in item) item.screenName = Qt.binding(() => pagesHost.panelHost.screenName);
                    if (modelData === "weather" || modelData === "network") {
                        item.active = Qt.binding(() => pageLoader.inView);
                    } else if ("active" in item) {
                        item.active = Qt.binding(() => pageLoader.isCurrent);
                    }
                    if (modelData === "launcher" && "autoFocus" in item) {
                        item.autoFocus = false;
                        item.searchFocusedChanged.connect(() => { pagesHost.panelHost.launcherTyping = item.searchFocused; });
                        item.closeRequested.connect(() => {
                            if (typeof masterWindow !== "undefined" && masterWindow.switchWidget) masterWindow.switchWidget("hidden", "");
                        });
                    }
                }
            }
        }
    }

    Loader {
        id: fileLoader
        anchors.fill: parent
        active: pagesHost.panelHost.fileMode || pagesHost.panelHost.fileT > 0
        visible: pagesHost.panelHost.fileT > 0
        opacity: pagesHost.panelHost.fileT
        asynchronous: true
        transform: Translate { y: -pagesHost.panelHost.s(24) * (1 - pagesHost.panelHost.fileT) }
        onActiveChanged: {
            if (active) setSource(Qt.resolvedUrl("FilePage.qml"), { panel: pagesHost.panelHost });
        }
        onLoaded: {
            if (!item) return;
            item.active = Qt.binding(() => pagesHost.panelHost.visible && pagesHost.panelHost.fileMode);
            if (pagesHost.panelHost.fileMode) item.forceActiveFocus();
        }
    }
}
