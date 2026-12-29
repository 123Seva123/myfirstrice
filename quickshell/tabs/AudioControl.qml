import QtQuick
import QtQuick.Layouts
import ".."

// Блок управления громкостью: заголовок с процентами, слайдер и кнопка выключения.
// Слайдер: клик и перетаскивание, стрелки влево/вправо меняют на 5%.
ColumnLayout {
    id: ctl
    property string title: ""
    property real value: 0
    property bool muted: false
    property string muteLabel: ""
    property string mutedLabel: ""
    signal setValue(real v)
    signal step(real d)
    signal toggleMute()

    spacing: 8

    RowLayout {
        Layout.fillWidth: true

        Text {
            text: ctl.title
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 14
            font.bold: true
        }
        Item { Layout.fillWidth: true }
        Text {
            text: Math.round(ctl.value * 100) + "%"
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 14
        }
    }

    Item {
        id: slider
        Layout.fillWidth: true
        Layout.preferredHeight: 28
        activeFocusOnTab: true

        // Прокручивает страницу так, чтобы ползунок с подписью был виден
        onActiveFocusChanged: {
            if (!activeFocus) return
            let page = parent
            while (page && page.contentY === undefined) page = page.parent
            if (!page) return
            const top = slider.mapToItem(page.contentItem, 0, 0).y
            const max = Math.max(0, page.contentHeight - page.height)
            if (top - 40 < page.contentY) page.contentY = Math.max(0, top - 40)
            else if (top + slider.height + 48 > page.contentY + page.height)
                page.contentY = Math.min(max, top + slider.height + 48 - page.height)
        }

        // Вверх/вниз: на соседнюю остановку от этого ползунка
        function leave(forward) {
            const next = slider.nextItemInFocusChain(forward)
            if (next && next !== slider) next.forceActiveFocus()
        }
        Keys.onUpPressed: leave(false)
        Keys.onDownPressed: leave(true)

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Right) {
                ctl.step(0.05)
                event.accepted = true
            } else if (event.key === Qt.Key_Left) {
                ctl.step(-0.05)
                event.accepted = true
            } else if (event.key === Qt.Key_M || event.key === Qt.Key_Space || event.text.toLowerCase() === "ь") {
                if (!event.isAutoRepeat) ctl.toggleMute()
                event.accepted = true
            } else if (event.key === Qt.Key_Home) {
                ctl.setValue(0)
                event.accepted = true
            } else if (event.key === Qt.Key_End) {
                ctl.setValue(1)
                event.accepted = true
            }
        }

        readonly property real knob: 20

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 8
            radius: Settings.r(4)
            color: Colors.surfaceContainerHighest
            border.width: slider.activeFocus ? 2 : 0
            border.color: Colors.primary

            Rectangle {
                width: ctl.value * (slider.width - slider.knob) + slider.knob / 2
                height: parent.height
                radius: Settings.r(4)
                color: ctl.muted ? Colors.mutedFill : Colors.primary
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: ctl.value * (slider.width - slider.knob)
            width: slider.knob
            height: slider.knob
            radius: Settings.r(slider.knob / 2)
            color: ctl.muted ? Colors.mutedFill : Colors.primary
            border.width: 2
            border.color: Colors.surfaceContainer
        }

        KeyboardMouseArea {
            anchors.fill: parent
            keyboardEnabled: false
            preventStealing: true
            cursorShape: Qt.PointingHandCursor

            function setFrom(mx) {
                ctl.setValue((mx - slider.knob / 2) / (slider.width - slider.knob))
            }

            onPressed: mouse => setFrom(mouse.x)
            onPositionChanged: mouse => { if (pressed) setFrom(mouse.x) }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 32
        radius: Settings.r(999)
        color: ctl.muted ? Colors.primary
             : muteMouse.containsMouse ? Settings.fillHover
             : Settings.fill
        border.width: 0

        Text {
            anchors.centerIn: parent
            text: ctl.muted ? ctl.mutedLabel : ctl.muteLabel
            color: ctl.muted ? Colors.textOnPrimary : Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 13
        }
        KeyboardMouseArea {
            id: muteMouse
            keyboardEnabled: false
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ctl.toggleMute()
        }
    }
}
