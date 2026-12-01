import QtQuick

// Parallax tiled star layer for BubbleMonitor's space background.
Item {
    id: layer
    property var spaceRef
    property url source
    property real depth: 0.2
    property real grow: 0.1
    readonly property real k: 1 - layer.grow / 2 + layer.grow * (spaceRef ? spaceRef.zoomT : 0)
    readonly property real tile: 512
    anchors.fill: parent
    Item {
        anchors.fill: parent
        transform: Scale { origin.x: layer.width / 2; origin.y: layer.height / 2; xScale: layer.k; yScale: layer.k }
        Image {
            source: layer.source
            fillMode: Image.Tile
            width: layer.width / layer.k + 4 * layer.tile
            height: layer.height / layer.k + 4 * layer.tile
            readonly property real ox: layer.spaceRef ? (((layer.spaceRef.panX * layer.depth / layer.k) % layer.tile + layer.tile) % layer.tile) : 0
            readonly property real oy: layer.spaceRef ? (((layer.spaceRef.panY * layer.depth / layer.k) % layer.tile + layer.tile) % layer.tile) : 0
            x: (layer.width - width) / 2 + ox
            y: (layer.height - height) / 2 + oy
            smooth: true
        }
    }
}
