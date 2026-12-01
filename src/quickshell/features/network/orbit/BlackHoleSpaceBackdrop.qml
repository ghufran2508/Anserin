import QtQuick

Item {
    id: spaceWallpaper
    property var hostView: null
    clip: true

    function rebakeTiles() {
        farStarSource.scheduleUpdate();
        nearStarSource.scheduleUpdate();
        smokeTex.scheduleUpdate();
    }
    Component.onCompleted: Qt.callLater(rebakeTiles)

    Connections {
        target: spaceWallpaper.hostView
        function onIsFullscreenChanged() { Qt.callLater(spaceWallpaper.rebakeTiles); }
        function onActiveChanged() { if (spaceWallpaper.hostView && spaceWallpaper.hostView.active) Qt.callLater(spaceWallpaper.rebakeTiles); }
        function onEntranceReadyChanged() { if (spaceWallpaper.hostView && spaceWallpaper.hostView.entranceReady) Qt.callLater(spaceWallpaper.rebakeTiles); }
    }

    Rectangle {
        anchors.fill: parent
        color: "#020204"
    }

    ShaderEffect {
        id: farStarBake
        width: 512; height: 512
        property real layerMode: 0.0
        property color accentColor: spaceWallpaper.hostView ? spaceWallpaper.hostView.goldAccent : "#f5c278"
        fragmentShader: Qt.resolvedUrl("shaders/star_tile_bake.frag.qsb")
    }
    ShaderEffect {
        id: nearStarBake
        width: 768; height: 768
        property real layerMode: 1.0
        property color accentColor: spaceWallpaper.hostView ? spaceWallpaper.hostView.goldAccent : "#f5c278"
        fragmentShader: Qt.resolvedUrl("shaders/star_tile_bake.frag.qsb")
    }
    ShaderEffect {
        id: smokeBake
        width: 960; height: 540
        property vector2d res: Qt.vector2d(width, height)
        fragmentShader: Qt.resolvedUrl("shaders/dark_cosmos_smoke.frag.qsb")
    }

    ShaderEffectSource {
        id: farStarSource
        sourceItem: farStarBake
        textureSize: Qt.size(512, 512)
        hideSource: true
        live: false
        smooth: true
        visible: false
    }
    ShaderEffectSource {
        id: nearStarSource
        sourceItem: nearStarBake
        textureSize: Qt.size(768, 768)
        hideSource: true
        live: false
        smooth: true
        visible: false
    }

    ShaderEffect {
        anchors.fill: parent
        z: 0
        opacity: spaceWallpaper.hostView ? spaceWallpaper.hostView.bhReveal : 0
        visible: spaceWallpaper.hostView ? (spaceWallpaper.hostView.bhReveal > 0.01) : false
        property real zoom: spaceWallpaper.hostView ? spaceWallpaper.hostView.camZ : 1
        property vector2d res: Qt.vector2d(width, height)
        property vector2d camPos: spaceWallpaper.hostView ? Qt.vector2d(spaceWallpaper.hostView.camX / 960.0, spaceWallpaper.hostView.camY / 960.0) : Qt.vector2d(0, 0)
        property vector2d hoverOffset: Qt.vector2d(0.0, 0.0)
        property var farStarTex: farStarSource
        property var nearStarTex: farStarSource
        fragmentShader: Qt.resolvedUrl("shaders/nebula_stars.frag.qsb")
    }

    ShaderEffectSource {
        id: smokeTex
        anchors.fill: parent
        z: 0.5
        sourceItem: smokeBake
        textureSize: Qt.size(960, 540)
        hideSource: true
        live: false
        smooth: true
        opacity: 0.32 * (spaceWallpaper.hostView ? spaceWallpaper.hostView.bhReveal : 0)
        visible: spaceWallpaper.hostView ? (spaceWallpaper.hostView.bhReveal > 0.01) : false
    }

    ShaderEffect {
        anchors.fill: parent
        z: 2
        opacity: spaceWallpaper.hostView ? spaceWallpaper.hostView.bhReveal : 0
        visible: spaceWallpaper.hostView ? (spaceWallpaper.hostView.bhReveal > 0.01) : false
        property real zoom: spaceWallpaper.hostView ? spaceWallpaper.hostView.camZ : 1
        property vector2d res: Qt.vector2d(width, height)
        property vector2d camPos: spaceWallpaper.hostView ? Qt.vector2d(spaceWallpaper.hostView.camX / 960.0, spaceWallpaper.hostView.camY / 960.0) : Qt.vector2d(0, 0)
        property var nearStarTex: nearStarSource
        fragmentShader: Qt.resolvedUrl("shaders/star_near_layer.frag.qsb")
    }
}
