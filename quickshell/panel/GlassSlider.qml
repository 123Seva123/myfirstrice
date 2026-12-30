import QtQuick
import QtQuick.Layouts
import ".."

// Ползунок 0…to для настроек стекла. Значение применяется сразу, пока тянешь
RowLayout {
    id: row
    spacing: 10

    property string title: ""
    property int value: 0
    property int to: 100
    signal moved(int value)

    function set(v) { row.moved(Math.max(0, Math.min(row.to, Math.round(v)))) }

    Text {
        Layout.preferredWidth: 110
        text: row.title
        color: Colors.text
        font.family: Settings.uiFontFamily
        font.pixelSize: 13
    }
    Item {
        id: slider
        Layout.fillWidth: true
        Layout.preferredHeight: 22
        activeFocusOnTab: true
        readonly property real knob: 16
        readonly property real level: row.value / row.to

        Keys.onLeftPressed: row.set(row.value - 5)
        Keys.onRightPressed: row.set(row.value + 5)

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 6
            radius: Settings.r(3)
            color: Colors.surfaceContainerHighest
            border.width: slider.activeFocus ? 2 : 0
            border.color: Colors.primary

            Rectangle {
                width: slider.level * (slider.width - slider.knob) + slider.knob / 2
                height: parent.height
                radius: Settings.r(3)
                color: Colors.primary
            }
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: slider.level * (slider.width - slider.knob)
            width: slider.knob
            height: slider.knob
            radius: Settings.r(slider.knob / 2)
            color: Colors.primary
        }
        KeyboardMouseArea {
            anchors.fill: parent
            keyboardEnabled: false
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            function setFrom(mx) { row.set(row.to * (mx - slider.knob / 2) / (slider.width - slider.knob)) }
            onPressed: mouse => setFrom(mouse.x)
            onPositionChanged: mouse => { if (pressed) setFrom(mouse.x) }
        }
    }
    Text {
        Layout.preferredWidth: 28
        horizontalAlignment: Text.AlignRight
        text: row.value
        color: Colors.text
        font.family: Settings.uiFontFamily
        font.pixelSize: 13
    }
}
