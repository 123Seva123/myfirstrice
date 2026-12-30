import QtQuick
import Quickshell.Io
import ".."

// «Жидкое стекло»: копия обоев под этим местом экрана с преломлением у кромки и бликом (glass.frag).
// Годится там, где позади только обои (бар резервирует своё место). Окна сквозь такое стекло не видны.
// Пока шейдер не собран (glass/build.sh) или обои не прочитались, рисуется обычная полупрозрачная заливка.
Item {
    id: glass

    // Где левый верхний угол стекла на экране и размер самого экрана
    property point origin: Qt.point(0, 0)
    property size screenSize: Qt.size(1, 1)

    property real topLeftRadius: 0
    property real topRightRadius: 0
    property real bottomRightRadius: 0
    property real bottomLeftRadius: 0

    property bool shaderBuilt: false
    readonly property bool ready: shaderBuilt && image.status === Image.Ready

    FileView {
        path: Qt.resolvedUrl("glass.frag.qsb").toString().replace("file://", "")
        printErrors: false
        onLoaded: glass.shaderBuilt = true
    }

    Image {
        id: image
        visible: false
        source: Settings.wallpaperPath !== "" ? "file://" + encodeURI(Settings.wallpaperPath).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""
        sourceSize: glass.screenSize
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        mipmap: true
    }

    Rectangle {
        anchors.fill: parent
        visible: !glass.ready
        color: Qt.alpha(Colors[Settings.barColor] ?? Colors.primaryContainer, 0.7)
        topLeftRadius: glass.topLeftRadius
        topRightRadius: glass.topRightRadius
        bottomRightRadius: glass.bottomRightRadius
        bottomLeftRadius: glass.bottomLeftRadius
    }

    Loader {
        anchors.fill: parent
        active: glass.ready
        sourceComponent: ShaderEffect {
            property var wallpaper: image
            readonly property real refraction: Settings.glassRefraction * 0.4
            readonly property real blur: Settings.glassBlur * 0.3
            readonly property size size: Qt.size(width, height)
            readonly property point origin: glass.origin
            readonly property size screenSize: glass.screenSize
            readonly property size imageSize: Qt.size(Math.max(1, image.implicitWidth), Math.max(1, image.implicitHeight))
            readonly property vector4d radii: Qt.vector4d(glass.topLeftRadius, glass.topRightRadius,
                                                          glass.bottomRightRadius, glass.bottomLeftRadius)
            readonly property vector4d flush: Qt.vector4d(
                glass.origin.x <= 0 ? 1 : 0,
                glass.origin.y <= 0 ? 1 : 0,
                glass.origin.x + width >= glass.screenSize.width ? 1 : 0,
                glass.origin.y + height >= glass.screenSize.height ? 1 : 0)
            readonly property color tint: Qt.alpha(Colors[Settings.barColor] ?? Colors.primaryContainer,
                                                   Settings.glassTint / 100)

            vertexShader: Qt.resolvedUrl("glass.vert.qsb")
            fragmentShader: Qt.resolvedUrl("glass.frag.qsb")
        }
    }
}
