import QtQuick
import "../../"

Row {
    id: dotsRow
    property var hostWin: null
    property color dotCol: ThemeBackend.text
    spacing: hostWin ? hostWin.s(4) : Scaler.s(4)

    Repeater {
        model: 3
        Rectangle {
            width: dotsRow.hostWin ? dotsRow.hostWin.s(5) : Scaler.s(5)
            height: width
            radius: width / 2
            color: dotsRow.dotCol
            SequentialAnimation on y {
                loops: Animation.Infinite
                running: dotsRow.hostWin ? (dotsRow.hostWin.visible && dotsRow.visible) : dotsRow.visible
                PauseAnimation { duration: index * 100 }
                NumberAnimation { from: 0; to: dotsRow.hostWin ? dotsRow.hostWin.s(-5) : Scaler.s(-5); duration: 250; easing.type: Easing.OutSine }
                NumberAnimation { from: dotsRow.hostWin ? dotsRow.hostWin.s(-5) : Scaler.s(-5); to: 0; duration: 250; easing.type: Easing.InSine }
                PauseAnimation { duration: (2 - index) * 100 }
            }
        }
    }
}
