import QtQuick
import "../../"

// Vertical left-side style editor card for Edit module: shares the exact visual DNA of PanelEditorRail
// (372px wide, 28px rounded base surface, header with icon badge + title + Done button at top-right,
// and a clean scrollable body for grouped controls).
Rectangle {
    id: card
    property string icon: "󰏘"
    property string title: ""
    property string subtitle: ""
    property real maxHeight: s(760)
    default property alias content: bodyCol.data
    signal finished()

    function s(v) { return Scaler.s(v); }

    width: s(372)
    readonly property real headH: s(68)
    readonly property real padX: s(18)
    readonly property real padBottom: s(18)
    readonly property real wantedH: headH + s(14) + bodyCol.implicitHeight + padBottom
    implicitWidth: s(372)
    implicitHeight: Math.min(Math.max(headH + s(40), maxHeight), wantedH)
    height: implicitHeight
    onVisibleChanged: if (!visible) flick.contentY = 0

    radius: s(28)
    color: Qt.alpha(ThemeBackend.base, 0.96)
    border.width: 1
    border.color: Qt.alpha(ThemeBackend.surface2, 0.6)

    // Absorb clicks on card padding so clicking inside never dismisses the editor
    MouseArea { anchors.fill: parent }

    // ---------- Header (icon badge + title/subtitle + Done button at top-right) ----------
    Item {
        id: header
        anchors.left: parent.left; anchors.right: parent.right
        anchors.top: parent.top
        height: card.headH

        Rectangle {
            id: iconBadge
            x: card.padX
            anchors.verticalCenter: parent.verticalCenter
            width: card.s(36); height: width; radius: card.s(12)
            color: Qt.alpha(ThemeBackend.mauve, 0.16)
            border.width: 1
            border.color: Qt.alpha(ThemeBackend.mauve, 0.28)
            Text {
                anchors.centerIn: parent
                text: card.icon
                font.family: ThemeBackend.iconFont
                font.pixelSize: Math.round(card.s(17))
                color: ThemeBackend.mauve
            }
        }

        Column {
            anchors.left: iconBadge.right; anchors.leftMargin: card.s(11)
            anchors.right: doneBtn.left; anchors.rightMargin: card.s(10)
            anchors.verticalCenter: parent.verticalCenter
            spacing: card.s(1)
            Text {
                width: parent.width
                text: card.title
                elide: Text.ElideRight
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Math.round(card.s(15.5))
                font.weight: Font.DemiBold
                color: ThemeBackend.text
            }
            Text {
                width: parent.width
                visible: card.subtitle !== ""
                text: card.subtitle
                elide: Text.ElideRight
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Math.round(card.s(11))
                color: ThemeBackend.subtext0
            }
        }

        Rectangle {
            id: doneBtn
            anchors.right: parent.right; anchors.rightMargin: card.padX
            anchors.verticalCenter: parent.verticalCenter
            width: doneRow.implicitWidth + card.s(20)
            height: card.s(32); radius: height / 2
            color: doneMa.pressed ? Qt.darker(ThemeBackend.mauve, 1.12)
                 : doneMa.containsMouse ? Qt.lighter(ThemeBackend.mauve, 1.06) : ThemeBackend.mauve
            Behavior on color { ColorAnimation { duration: 140 } }
            Row {
                id: doneRow
                anchors.centerIn: parent
                spacing: card.s(5)
                Text {
                    text: "󰄬"
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: Math.round(card.s(13))
                    color: ThemeBackend.crust
                }
                Text {
                    text: I18n.t("widgets.redactor.done")
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: Math.round(card.s(12))
                    font.weight: Font.DemiBold
                    color: ThemeBackend.crust
                }
            }
            MouseArea {
                id: doneMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Sounds.playSfx("reusables/clickbutton/click.wav");
                    card.finished();
                }
            }
        }

        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right
            anchors.leftMargin: card.padX; anchors.rightMargin: card.padX
            anchors.bottom: parent.bottom
            height: 1
            color: Qt.alpha(ThemeBackend.surface2, 0.45)
        }
    }

    // ---------- Scrollable Body ----------
    Flickable {
        id: flick
        anchors.top: header.bottom; anchors.topMargin: card.s(14)
        anchors.left: parent.left; anchors.right: parent.right
        anchors.bottom: parent.bottom; anchors.bottomMargin: card.padBottom
        anchors.leftMargin: card.padX; anchors.rightMargin: card.padX
        contentWidth: width
        contentHeight: bodyCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height + 2

        Column {
            id: bodyCol
            width: flick.width
            spacing: card.s(12)
        }
    }
}
