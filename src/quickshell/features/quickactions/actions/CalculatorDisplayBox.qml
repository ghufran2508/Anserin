import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../../"
import "../../../ui"

Rectangle {
    id: displayBox
    property var hostRoot: null
    readonly property alias field: field
    readonly property alias historyList: historyList

    function s(v) { return hostRoot ? hostRoot.s(v) : Scaler.s(v); }

    radius: ThemeBackend.borderRadius
    clip: true
    color: displayGlass.active ? "transparent" : Qt.alpha(ThemeBackend.surface0, 1.0)

    GlassFill {
        id: displayGlass
        anchors.fill: parent
        radius: parent.radius
        tintColor: ThemeBackend.surface0
        tintAmount: 0.3
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0

            Text {
                anchors.centerIn: parent
                width: parent.width - displayBox.s(28)
                visible: !displayBox.hostRoot || displayBox.hostRoot.history.length === 0
                text: I18n.t("quickactions.calculator.no_history")
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
                color: ThemeBackend.subtext0
                font.family: ThemeBackend.fontFamily
                font.pixelSize: displayBox.s(13)
            }

            ListView {
                id: historyList
                anchors.fill: parent
                clip: true
                verticalLayoutDirection: ListView.BottomToTop
                model: displayBox.hostRoot ? displayBox.hostRoot.history.length : 0
                boundsBehavior: Flickable.StopAtBounds

                ScrollBar.vertical: ScrollBar {
                    active: historyList.moving
                    policy: ScrollBar.AsNeeded
                    width: displayBox.s(4)
                    contentItem: Rectangle {
                        implicitWidth: displayBox.s(4)
                        radius: displayBox.s(2)
                        color: ThemeBackend.surface2
                    }
                }

                delegate: Item {
                    id: historyRow
                    width: historyList.width
                    height: displayBox.s(36)
                    property var entry: (displayBox.hostRoot && displayBox.hostRoot.history.length > index) ? displayBox.hostRoot.history[displayBox.hostRoot.history.length - 1 - index] : null

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: Qt.alpha(ThemeBackend.surface2, 0.5)
                    }

                    Item {
                        anchors.left: parent.left
                        anchors.leftMargin: displayBox.s(14)
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width * 0.45
                        height: parent.height

                        Text {
                            anchors.fill: parent
                            text: historyRow.entry ? historyRow.entry.expr : ""
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                            color: exprMouse.containsMouse ? ThemeBackend.blue : ThemeBackend.text
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: displayBox.s(15)
                        }

                        MouseArea {
                            id: exprMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (!historyRow.entry || !displayBox.hostRoot) return;
                                if (mouse.button === Qt.RightButton) displayBox.hostRoot.copyText(historyRow.entry.expr);
                                else displayBox.hostRoot.insertText(historyRow.entry.expr);
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "="
                        color: ThemeBackend.subtext0
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: displayBox.s(14)
                    }

                    Item {
                        anchors.right: parent.right
                        anchors.rightMargin: displayBox.s(14)
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width * 0.4
                        height: parent.height

                        Text {
                            anchors.fill: parent
                            text: historyRow.entry ? historyRow.entry.result : ""
                            horizontalAlignment: Text.AlignRight
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideLeft
                            color: resultMouse.containsMouse ? ThemeBackend.blue : ThemeBackend.text
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: displayBox.s(16)
                            font.bold: true
                        }

                        MouseArea {
                            id: resultMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (!historyRow.entry || !displayBox.hostRoot) return;
                                if (mouse.button === Qt.RightButton) displayBox.hostRoot.copyText(historyRow.entry.result);
                                else displayBox.hostRoot.insertText(historyRow.entry.result);
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Qt.alpha(ThemeBackend.surface2, 0.5)
        }

        Text {
            Layout.fillWidth: true
            Layout.fillHeight: false
            Layout.preferredHeight: visible ? displayBox.s(22) : 0
            Layout.leftMargin: displayBox.s(14)
            Layout.rightMargin: displayBox.s(14)
            visible: text !== ""
            text: displayBox.hostRoot ? displayBox.hostRoot.subText : ""
            horizontalAlignment: Text.AlignRight
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideLeft
            font.family: ThemeBackend.fontFamily
            font.pixelSize: displayBox.s(15)
            color: (displayBox.hostRoot && displayBox.hostRoot.errorCode !== "") ? ThemeBackend.red : ThemeBackend.subtext0
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: false
            Layout.preferredHeight: displayBox.s(54)
            Layout.leftMargin: displayBox.s(6)
            Layout.rightMargin: displayBox.s(14)
            spacing: displayBox.s(8)

            Input {
                id: field
                Layout.fillWidth: true
                Layout.fillHeight: true
                baseColor: "transparent"
                accentColor: ThemeBackend.blue
                textColor: ThemeBackend.text
                subTextColor: ThemeBackend.subtext0
                cornerRadius: 0
                horizontalPadding: displayBox.s(8)
                fontPixelSize: Math.round(displayBox.s(26))
                horizontalAlignment: TextInput.AlignRight
                placeholderText: "0"
                isWidgetVisible: displayBox.hostRoot ? displayBox.hostRoot.visible : false
                onTextEdited: newText => { if (displayBox.hostRoot) displayBox.hostRoot.typed(newText); }
                onAccepted: { if (displayBox.hostRoot) displayBox.hostRoot.handle("equals"); }
            }
        }
    }
}
