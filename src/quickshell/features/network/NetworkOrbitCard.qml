import QtQuick
import Quickshell
import "../../"
import "../../ui"

Item {
    id: floatCardDelegateContainer
    property var hostWin: null
    property var orbitBox: null
    property var coreRep: null
    property var orbitModel: null
    property var itemModel: null
    property int itemIndex: 0

    function s(v) { return hostWin ? hostWin.s(v) : Scaler.s(v); }

    width: s(150); height: s(52)

    property bool isCardHovered: false
    property bool isLoaded: false
    opacity: (isLoaded && hostWin && hostWin.currentPower) ? 1.0 : 0.0
    visible: opacity > 0.01
    Behavior on opacity { enabled: floatCardDelegateContainer.hostWin ? floatCardDelegateContainer.hostWin.visible : false; NumberAnimation { duration: 400; easing.type: Easing.OutQuint } }

    property real entryAnim: isLoaded ? 1.0 : 0.0
    Behavior on entryAnim { enabled: floatCardDelegateContainer.hostWin ? floatCardDelegateContainer.hostWin.visible : false; NumberAnimation { duration: 600; easing.type: Easing.OutBack } }

    Connections {
        target: floatCardDelegateContainer.hostWin
        function onVisibleChanged() {
            if (!floatCardDelegateContainer.hostWin.visible) floatCardDelegateContainer.isLoaded = false;
        }
        function onCurrentPowerChanged() {
            if (!floatCardDelegateContainer.hostWin.currentPower) floatCardDelegateContainer.isLoaded = false;
        }
    }

    Timer {
        id: entranceTimer
        running: floatCardDelegateContainer.hostWin ? (floatCardDelegateContainer.hostWin.visible && floatCardDelegateContainer.hostWin.currentPower && !floatCardDelegateContainer.isLoaded) : false
        interval: (floatCardDelegateContainer.hostWin && floatCardDelegateContainer.hostWin.activeMode === "eth") ? (400 + (floatCardDelegateContainer.itemIndex * 60)) : (40 + (floatCardDelegateContainer.itemIndex * 30))
        onTriggered: floatCardDelegateContainer.isLoaded = true
    }

    Component.onCompleted: {
        if (hostWin && hostWin.visible && hostWin.currentPower) entranceTimer.restart();
    }

    property int myParentIdx: (itemModel && itemModel.parentIndex !== undefined && itemModel.parentIndex !== null) ? itemModel.parentIndex : -1
    readonly property bool isInfoNodeFlag: (itemModel && itemModel.isInfoNode !== undefined) ? Boolean(itemModel.isInfoNode) : false

    property int siblingsCount: {
        let c = 0;
        let m = orbitModel;
        if (m && typeof m.count === "number") {
            for (let i = 0; i < m.count; i++) {
                let d = m.get(i);
                if (d && (typeof d.parentIndex !== "undefined" ? d.parentIndex : -1) === myParentIdx) c++;
            }
        }
        return Math.max(1, c);
    }
    property int localIndex: {
        let idx = 0;
        let m = orbitModel;
        if (m && typeof m.count === "number") {
            for (let i = 0; i < itemIndex && i < m.count; i++) {
                let d = m.get(i);
                if (d && (typeof d.parentIndex !== "undefined" ? d.parentIndex : -1) === myParentIdx) idx++;
            }
        }
        return idx;
    }

    property real unifiedRatio: hostWin ? ((hostWin.activeMode === "wifi" || hostWin.activeMode === "eth") ? 0.0 : hostWin.multiTransitionState) : 0.0
    readonly property int totalModelCount: orbitModel ? orbitModel.count : 0

    property real activeCount: (unifiedRatio > 0.5 && myParentIdx !== -1) ? siblingsCount : totalModelCount
    property real dynamicScale: activeCount > 10 ? Math.max(0.6, 12.0 / activeCount) : (unifiedRatio > 0.5 ? (hostWin && hostWin.activeCoreCount > 2 ? 0.7 : 0.8) : 1.0)

    property real safeMultiShift: unifiedRatio
    property var pItem: (coreRep && myParentIdx !== -1 && myParentIdx >= 0 && myParentIdx < coreRep.count) ? coreRep.itemAt(myParentIdx) : null

    property real safeParentX: (orbitBox && pItem && !isNaN(pItem.x)) ? (orbitBox.width / 2) + (Math.cos(parentCoreAngle) * (pItem.myOrbitRadiusX || 0) * safeMultiShift * (pItem.activeTransition || 0)) : (orbitBox ? orbitBox.width / 2 : 0)
    property real safeParentY: (orbitBox && pItem && !isNaN(pItem.y)) ? (orbitBox.height / 2) + (Math.sin(parentCoreAngle) * (pItem.myOrbitRadiusY || 0) * safeMultiShift * (pItem.activeTransition || 0)) : (orbitBox ? orbitBox.height / 2 : 0)

    property real parentBaseAngle: pItem ? pItem.animatedBaseAngle : 0

    property real targetSingleBaseAngle: (itemIndex / Math.max(1, totalModelCount)) * Math.PI * 2
    property real singleBaseAngle: targetSingleBaseAngle
    Behavior on singleBaseAngle { enabled: floatCardDelegateContainer.hostWin ? floatCardDelegateContainer.hostWin.visible : false; NumberAnimation { duration: 800; easing.type: Easing.OutExpo } }

    property real singleLiveAngle: (hostWin ? hostWin.globalOrbitAngle * 1.5 : 0) + singleBaseAngle

    property real arcSpread: Math.PI * 0.8
    property real targetNodeOffset: (siblingsCount > 1) ? ((localIndex / (siblingsCount - 1)) - 0.5) * arcSpread : 0
    property real nodeOffset: targetNodeOffset
    Behavior on nodeOffset { enabled: floatCardDelegateContainer.hostWin ? floatCardDelegateContainer.hostWin.visible : false; NumberAnimation { duration: 800; easing.type: Easing.OutExpo } }

    property real parentCoreAngle: (hostWin ? hostWin.globalOrbitAngle * 1.5 : 0) + parentBaseAngle
    property real multiLiveAngle: myParentIdx === -1 ? singleLiveAngle : (parentCoreAngle + nodeOffset)

    property int ringIndex: isInfoNodeFlag ? 0 : itemIndex % 2
    property real targetRingOffset: ringIndex * s(32)
    property real ringOffset: targetRingOffset
    Behavior on ringOffset { enabled: floatCardDelegateContainer.hostWin ? floatCardDelegateContainer.hostWin.visible : false; NumberAnimation { duration: 800; easing.type: Easing.OutExpo } }

    property real singleRadX: isInfoNodeFlag ? s(253) : s(260) + ringOffset
    property real singleRadY: isInfoNodeFlag ? s(154) : s(160) + ringOffset

    property real multiRadX: isInfoNodeFlag ? (myParentIdx === -1 ? 0 : (hostWin && hostWin.activeCoreCount > 2 ? s(165) : s(149))) : s(270) + ringOffset
    property real multiRadY: isInfoNodeFlag ? (myParentIdx === -1 ? 0 : (hostWin && hostWin.activeCoreCount > 2 ? s(165) : s(149))) : s(190) + ringOffset

    property real currentRadX: (hostWin && hostWin.activeMode === "eth") ? s(253) : ((singleRadX * (1 - unifiedRatio)) + (multiRadX * unifiedRatio))
    property real currentRadY: (hostWin && hostWin.activeMode === "eth") ? s(154) : ((singleRadY * (1 - unifiedRatio)) + (multiRadY * unifiedRatio))
    property real currentAngle: (singleLiveAngle * (1 - unifiedRatio)) + (multiLiveAngle * unifiedRatio)

    property real pwrDrift: (hostWin && hostWin.currentPower) ? 0 : s(32)
    Behavior on pwrDrift { enabled: floatCardDelegateContainer.hostWin ? floatCardDelegateContainer.hostWin.visible : false; NumberAnimation { duration: 600; easing.type: Easing.OutQuint } }

    property real animRadX: (currentRadX + pwrDrift) * entryAnim
    property real animRadY: (currentRadY + pwrDrift) * entryAnim

    property real targetX: {
        if (!orbitBox) return 0;
        let tx = myParentIdx === -1
            ? (orbitBox.width / 2) - (width / 2) + Math.cos(currentAngle) * animRadX
            : safeParentX - (width / 2) + Math.cos(currentAngle) * animRadX;
        return isNaN(tx) ? (orbitBox.width / 2 - width / 2) : tx;
    }

    property real targetY: {
        if (!orbitBox) return 0;
        let ty = myParentIdx === -1
            ? (orbitBox.height / 2) - (height / 2) + Math.sin(currentAngle) * animRadY
            : safeParentY - (height / 2) + Math.sin(currentAngle) * animRadY;
        return isNaN(ty) ? (orbitBox.height / 2 - height / 2) : ty;
    }

    property real liveBob: (myParentIdx === -1 && isInfoNodeFlag && hostWin)
        ? Math.sin(hostWin.globalOrbitAngle * 6) * s(10) * (1 - unifiedRatio)
        : 0

    x: targetX
    y: targetY + liveBob

    property bool isHoveredOrHighlighted: isMyActionable ? fillBtn.isHoveredOrHighlighted : clickBtn.isHoveredOrHighlighted
    property real currentPopScale: isMyActionable ? fillBtn.popScale : clickBtn.popScale

    scale: (!isLoaded ? 0.0 : (isHoveredOrHighlighted ? dynamicScale * 1.025 : dynamicScale)) * currentPopScale
    Behavior on scale { enabled: floatCardDelegateContainer.hostWin ? floatCardDelegateContainer.hostWin.visible : false; NumberAnimation { duration: 250; easing.type: Easing.OutQuint } }
    z: floatCardDelegateContainer.isCardHovered ? 10 : itemIndex

    HoverHandler {
        id: cardHoverHandler
        enabled: floatCardDelegateContainer.hostWin ? floatCardDelegateContainer.hostWin.visible : false
        onHoveredChanged: {
            if (floatCardDelegateContainer.isCardHovered !== hovered) {
                floatCardDelegateContainer.isCardHovered = hovered;
                if (floatCardDelegateContainer.hostWin) {
                    if (hovered) floatCardDelegateContainer.hostWin.hoveredCardCount++;
                    else floatCardDelegateContainer.hostWin.hoveredCardCount = Math.max(0, floatCardDelegateContainer.hostWin.hoveredCardCount - 1);
                }
            }
        }
    }

    Component.onDestruction: {
        if (floatCardDelegateContainer.isCardHovered && floatCardDelegateContainer.hostWin) {
            floatCardDelegateContainer.isCardHovered = false;
            floatCardDelegateContainer.hostWin.hoveredCardCount = Math.max(0, floatCardDelegateContainer.hostWin.hoveredCardCount - 1);
        }
    }

    property string itemId: (itemModel && itemModel.id !== undefined) ? String(itemModel.id) : ""
    property bool isFailed: hostWin ? (hostWin.failedId === itemId) : false
    property bool isMyBusy: hostWin ? (hostWin.connectingId === itemId || !!hostWin.busyTasks[itemId]) : false

    property bool isPairedBT: hostWin ? (hostWin.activeMode === "bt" && itemModel && itemModel.action === "Connect") : false
    property bool isTargetWifi: hostWin ? (hostWin.activeMode === "wifi" && !hostWin.isWifiConn && itemId === hostWin.targetWifiSsid) : false
    property bool isSpecialAction: itemId === "action_scan" || itemId === "action_settings" || itemId === "ip_0" || itemId.indexOf("forget_") === 0
    property bool isHighlighted: isPairedBT || isTargetWifi || isSpecialAction

    property bool isCurrentlyConnected: {
        if (!hostWin) return false;
        if (hostWin.activeMode === "eth") return (hostWin.ethConnected && hostWin.ethConnected.id === itemId);
        if (hostWin.activeMode === "wifi") return (hostWin.wifiConnected && hostWin.wifiConnected.ssid === itemId);
        for (let i = 0; i < hostWin.btConnected.length; i++) {
            if (hostWin.btConnected[i] && hostWin.btConnected[i].mac === itemId) return true;
        }
        return false;
    }

    property real myFillLevel: isCurrentlyConnected ? 1.0 : 0.0

    property string myButtonText: {
        let n = (itemModel && itemModel.name !== undefined && itemModel.name !== null) ? String(itemModel.name) : "";
        return n !== "" ? n : ((itemModel && itemModel.ssid) ? String(itemModel.ssid) : "");
    }

    property string myButtonIcon: (itemModel && itemModel.icon !== undefined) ? String(itemModel.icon) : ""
    property bool isMyActionable: (itemModel && itemModel.isActionable !== undefined) ? Boolean(itemModel.isActionable) : true

    property color dynamicTextColor: {
        if (isFailed) return ThemeBackend.red;
        if (isHighlighted && hostWin) return hostWin.activeColor;
        return ThemeBackend.text;
    }

    function handleTrigger() {
        if (!hostWin || !itemModel) return;
        let currentCmd = itemModel.cmdStr !== undefined ? String(itemModel.cmdStr) : "";
        let currentAction = itemModel.action !== undefined ? String(itemModel.action) : "";
        let currentSsid = itemModel.ssid !== undefined ? String(itemModel.ssid) : "";
        let currentMac = itemModel.mac !== undefined ? String(itemModel.mac) : "";
        let currentIsInfoNode = isInfoNodeFlag;

        if (currentCmd === "TOGGLE_VIEW") {
            floatCardDelegateContainer.isCardHovered = false;
            hostWin.hoveredCardCount = 0;
            hostWin.showInfoView = !hostWin.showInfoView;
        } else if (currentIsInfoNode && currentAction === "IP Address") {
            let itemName = myButtonText;
            if (itemName && itemName !== "No IP" && itemName !== "Unknown") {
                Sounds.playSfx("network/switch.wav");
                Quickshell.execDetached(["bash", "-c", currentCmd]);
            }
        } else if (currentIsInfoNode && currentCmd) {
            if (currentCmd.indexOf("BT_FORGET_") === 0) {
                let macToForget = currentCmd.substring(10);
                hostWin.withBtOpLock(macToForget, function() {
                    let devList = hostWin.getBtDevicesList();
                    let devToForget = null;
                    for (let i = 0; i < devList.length; i++) {
                        if (devList[i] && devList[i].address === macToForget) { devToForget = devList[i]; break; }
                    }
                    if (!devToForget) return;

                    let map = Object.assign({}, hostWin.btDeviceMap);
                    delete map[macToForget];
                    hostWin.btDeviceMap = map;

                    let bt = hostWin.busyTasks; delete bt[macToForget]; hostWin.busyTasks = Object.assign({}, bt);
                    let dd = hostWin.disconnectingDevices; delete dd[macToForget]; hostWin.disconnectingDevices = Object.assign({}, dd);
                    if (hostWin.connectingId === macToForget) hostWin.connectingId = "";
                    if (hostWin.failedId === macToForget) hostWin.failedId = "";

                    devToForget.forget();
                    hostWin.requestBtRebuild();
                });
            } else {
                Quickshell.execDetached(["sh", "-c", currentCmd]);
            }
        } else {
            let sec = (itemModel.security !== undefined && itemModel.security) ? String(itemModel.security).trim().toLowerCase() : "";
            let isSecure = sec !== "" && sec !== "open" && sec !== "--" && sec !== "none";
            let isSaved = false;
            if (hostWin.wifiDevice && hostWin.wifiDevice.networks) {
                let nets = hostWin.wifiDevice.networks.values;
                for (let i = 0; i < nets.length; i++) {
                    let n = nets[i];
                    if (n && n.name === currentSsid && n.known) { isSaved = true; break; }
                }
            }

            if (hostWin.activeMode === "wifi" && isSecure && !isSaved) {
                hostWin.pendingWifiSsid = currentSsid;
                hostWin.pendingWifiId = itemId;
            } else {
                hostWin.connectDevice(hostWin.activeMode, itemId, hostWin.activeMode === "wifi" ? currentSsid : (hostWin.activeMode === "eth" ? itemId : currentMac), "");
            }
        }
    }

    FillButton {
        id: fillBtn
        visible: floatCardDelegateContainer.isMyActionable
        enabled: !floatCardDelegateContainer.isMyBusy && !(floatCardDelegateContainer.hostWin && floatCardDelegateContainer.hostWin.isBtOpBusy(floatCardDelegateContainer.itemId))
        anchors.fill: parent
        cornerRadius: ThemeBackend.borderRadius
        fillDuration: 600
        buttonText: ""
        buttonIcon: ""
        accentColor: floatCardDelegateContainer.hostWin ? floatCardDelegateContainer.hostWin.activeColor : ThemeBackend.mauve
        baseColor: ThemeBackend.base
        hoverColor: ThemeBackend.surface0
        textColor: floatCardDelegateContainer.dynamicTextColor
        filledTextColor: ThemeBackend.crust
        action_highlight: floatCardDelegateContainer.isHighlighted
        contentAlignment: Qt.AlignLeft
        horizontalPadding: floatCardDelegateContainer.s(10)
        textFontSize: floatCardDelegateContainer.s(12)
        iconFontSize: floatCardDelegateContainer.s(18)
        fillLevel: floatCardDelegateContainer.myFillLevel
        onTriggered: floatCardDelegateContainer.handleTrigger()
    }

    ClickButton {
        id: clickBtn
        visible: !floatCardDelegateContainer.isMyActionable
        enabled: !floatCardDelegateContainer.isMyBusy && !(floatCardDelegateContainer.hostWin && floatCardDelegateContainer.hostWin.isBtOpBusy(floatCardDelegateContainer.itemId))
        anchors.fill: parent
        cornerRadius: ThemeBackend.borderRadius
        accentColor: ThemeBackend.surface0
        textColor: floatCardDelegateContainer.dynamicTextColor
        action_highlight: floatCardDelegateContainer.isHighlighted
        buttonText: ""
        buttonIcon: ""
        onTriggered: floatCardDelegateContainer.handleTrigger()
    }

    Item {
        id: cardContentOverlay
        anchors.fill: parent

        Item {
            id: baseContent
            anchors.fill: parent
            anchors.leftMargin: floatCardDelegateContainer.s(10)
            anchors.rightMargin: floatCardDelegateContainer.s(10)

            Row {
                id: baseRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: floatCardDelegateContainer.s(6)
                height: parent.height

                Text {
                    id: overlayIcon
                    visible: floatCardDelegateContainer.myButtonIcon !== ""
                    text: floatCardDelegateContainer.myButtonIcon
                    font.family: "Iosevka Nerd Font"
                    font.pixelSize: floatCardDelegateContainer.s(18)
                    color: floatCardDelegateContainer.dynamicTextColor
                    anchors.verticalCenter: parent.verticalCenter
                    Behavior on color { enabled: floatCardDelegateContainer.hostWin ? floatCardDelegateContainer.hostWin.visible : false; ColorAnimation { duration: 200 } }
                }

                Item {
                    id: marqueeClip
                    width: floatCardDelegateContainer.width - floatCardDelegateContainer.s(20) - (overlayIcon.visible ? overlayIcon.implicitWidth + floatCardDelegateContainer.s(6) : 0)
                    height: parent.height
                    clip: true

                    Item {
                        id: marqueeContainer
                        height: parent.height
                        width: marqueeRow.implicitWidth

                        Row {
                            id: marqueeRow
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: floatCardDelegateContainer.s(30)

                            Text {
                                id: overlayTextMain
                                text: floatCardDelegateContainer.myButtonText
                                font.family: ThemeBackend.fontFamily
                                font.weight: Font.Bold
                                font.pixelSize: floatCardDelegateContainer.s(12)
                                color: floatCardDelegateContainer.dynamicTextColor
                                Behavior on color { enabled: floatCardDelegateContainer.hostWin ? floatCardDelegateContainer.hostWin.visible : false; ColorAnimation { duration: 200 } }

                                onTextChanged: {
                                    marqueeContainer.x = 0;
                                    if (implicitWidth > marqueeClip.width && floatCardDelegateContainer.hostWin && floatCardDelegateContainer.hostWin.visible) marqueeAnim.restart();
                                    else marqueeAnim.stop();
                                }
                            }

                            Text {
                                id: overlayTextClone
                                text: floatCardDelegateContainer.myButtonText
                                font.family: ThemeBackend.fontFamily
                                font.weight: Font.Bold
                                font.pixelSize: floatCardDelegateContainer.s(12)
                                color: overlayTextMain.color
                                visible: overlayTextMain.implicitWidth > marqueeClip.width
                            }
                        }

                        SequentialAnimation on x {
                            id: marqueeAnim
                            loops: Animation.Infinite
                            running: floatCardDelegateContainer.hostWin ? (floatCardDelegateContainer.hostWin.visible && overlayTextMain.implicitWidth > marqueeClip.width) : false

                            PauseAnimation { duration: 3000 }
                            NumberAnimation {
                                from: 0
                                to: -(overlayTextMain.implicitWidth + floatCardDelegateContainer.s(30))
                                duration: (overlayTextMain.implicitWidth + floatCardDelegateContainer.s(30)) * 25
                            }
                            PropertyAction { target: marqueeContainer; property: "x"; value: 0 }
                        }
                    }
                }
            }
        }

        Item {
            id: filledClipItem
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: parent.width * (floatCardDelegateContainer.isMyActionable ? fillBtn.fillLevel : 0.0)
            clip: true
            visible: width > 0

            Item {
                width: cardContentOverlay.width
                height: cardContentOverlay.height
                anchors.left: parent.left
                anchors.top: parent.top

                Item {
                    anchors.fill: parent
                    anchors.leftMargin: floatCardDelegateContainer.s(10)
                    anchors.rightMargin: floatCardDelegateContainer.s(10)

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: floatCardDelegateContainer.s(6)
                        height: parent.height

                        Text {
                            visible: floatCardDelegateContainer.myButtonIcon !== ""
                            text: floatCardDelegateContainer.myButtonIcon
                            font.family: "Iosevka Nerd Font"
                            font.pixelSize: floatCardDelegateContainer.s(18)
                            color: ThemeBackend.crust
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Item {
                            width: marqueeClip.width
                            height: parent.height
                            clip: true

                            Item {
                                height: parent.height
                                width: marqueeContainer.width
                                x: marqueeContainer.x

                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: floatCardDelegateContainer.s(30)

                                    Text {
                                        text: floatCardDelegateContainer.myButtonText
                                        font.family: ThemeBackend.fontFamily
                                        font.weight: Font.Bold
                                        font.pixelSize: floatCardDelegateContainer.s(12)
                                        color: ThemeBackend.crust
                                    }

                                    Text {
                                        text: floatCardDelegateContainer.myButtonText
                                        font.family: ThemeBackend.fontFamily
                                        font.weight: Font.Bold
                                        font.pixelSize: floatCardDelegateContainer.s(12)
                                        color: ThemeBackend.crust
                                        visible: overlayTextMain.implicitWidth > marqueeClip.width
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
