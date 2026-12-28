import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import ".."

// Одна настройка: ползунок и поле для ввода числа. По умолчанию проценты прозрачности (30–100).
// Значение читается из файла, который пишет scripts/set-opacity.sh.
ColumnLayout {
    id: row
    spacing: 4

    property string title: ""
    property string role: ""
    property string path: ""
    property int fallback: 100
    property int from: 30
    property int to: 100
    property int step: 5
    property string unit: "%"
    // Во сколько раз число в панели больше записанного в файле (проценты: в файле доли)
    property real scale100: 100

    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    property int value: fallback
    // Значение, которое ждёт записи, пока скрипт занят; -1 — нет
    property int pending: -1

    function clampValue(v) { return Math.max(row.from, Math.min(row.to, Math.round(v))) }

    function apply() {
        if (writer.running) { row.pending = row.value; return }
        writer.command = ["bash", row.config + "/quickshell/scripts/set-opacity.sh", row.role, String(row.value)]
        writer.running = true
    }

    Process {
        id: writer
        onExited: {
            if (row.pending < 0) return
            row.pending = -1
            row.apply()
        }
    }

    FileView {
        path: row.config + "/" + row.path
        // До первого изменения файла нет, это не ошибка
        printErrors: false
        onLoaded: {
            const m = text().match(/[0-9.]+/)
            if (m) row.value = row.clampValue(Number(m[0]) * row.scale100)
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            Layout.fillWidth: true
            text: row.title
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 13
        }
        Rectangle {
            Layout.preferredWidth: 48
            Layout.preferredHeight: 28
            radius: Settings.r(8)
            color: Settings.fill
            border.width: input.activeFocus ? 2 : 0
            border.color: Colors.primary

            TextInput {
                id: input
                anchors.fill: parent
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                activeFocusOnTab: true
                selectByMouse: true
                color: Colors.text
                font.family: Settings.uiFontFamily
                font.pixelSize: 13
                validator: IntValidator { bottom: 0; top: 100 }
                onEditingFinished: {
                    if (text !== "" && Number(text) !== row.value) {
                        row.value = row.clampValue(Number(text))
                        row.apply()
                    }
                    text = Qt.binding(() => String(row.value))
                }
                Component.onCompleted: text = Qt.binding(() => String(row.value))
            }
        }
        Text {
            text: row.unit
            visible: row.unit !== ""
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 13
        }
    }

    Item {
        id: slider
        Layout.fillWidth: true
        Layout.preferredHeight: 22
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
        readonly property real knob: 16
        readonly property real level: (row.value - row.from) / (row.to - row.from)

        function set(v) {
            row.value = row.clampValue(v)
            row.apply()
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Right) slider.set(row.value + row.step)
            else if (event.key === Qt.Key_Left) slider.set(row.value - row.step)
            else return
            event.accepted = true
        }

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

            // Пока тянем, меняется только число; применяется, когда кнопку отпустили
            function setFrom(mx) {
                row.value = row.clampValue(row.from + (row.to - row.from) * (mx - slider.knob / 2) / (slider.width - slider.knob))
            }
            onPressed: mouse => setFrom(mouse.x)
            onPositionChanged: mouse => { if (pressed) setFrom(mouse.x) }
            onReleased: row.apply()
        }
    }
}
