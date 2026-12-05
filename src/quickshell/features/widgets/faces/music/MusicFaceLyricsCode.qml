import QtQuick
import "../../../../ui"
import "../../../../"

// The Lyrics widget's "Code" style: the song typed as code (CodeLyricsView, the same view as the Music page's
// Code lyrics). It keeps Lyrics fetching itself while shown (ownSubscription) and stops when hidden.
Item {
    id: root
    anchors.fill: parent
    clip: true

    property real minWidth: 220
    property real minHeight: 80
    property real maxWidth: 2400
    property real maxHeight: 1200
    property real minAspect: 0.6
    property real maxAspect: 8.0
    property bool isRound: false

    CodeLyricsView {
        anchors.fill: parent
        ownSubscription: true
        // grows with the widget, about 6 rows high and 26 characters wide at least
        fontSize: Math.max(Scaler.s(10), Math.min(Scaler.s(20), root.height / 6.5, root.width / 26))
    }
}
