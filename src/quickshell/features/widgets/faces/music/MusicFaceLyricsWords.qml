import QtQuick
import "../../../../ui"
import "../../../../"

// The Lyrics widget's "Words" style: the word being sung, alone and centred (WordLyricsView, the same view as the
// Music page's Words lyrics). Plain text, no box or effect. It keeps Lyrics fetching itself while shown and stops
// when hidden.
Item {
    id: root
    anchors.fill: parent
    clip: true

    property real minWidth: 160
    property real minHeight: 50
    property real maxWidth: 2400
    property real maxHeight: 1200
    property real minAspect: 0.5
    property real maxAspect: 10.0
    property bool isRound: false

    WordLyricsView {
        anchors.fill: parent
        ownSubscription: true
        // grows with the widget; a long word shrinks to fit
        fontSize: Math.max(Scaler.s(14), Math.min(root.height * 0.55, root.width * 0.2))
    }
}
