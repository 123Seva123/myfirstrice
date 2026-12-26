import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import ".."

// Режим темы: «Из обоев» (палитра по обоям), «Тёмная» и «Светлая» (фиксированные палитры). Выбор запускает
// matugen/apply-theme.sh: он пересчитывает палитру и переключает Qt-приложения (через qt6ct), GTK-приложения
// и браузеры. Режим хранится в ~/.cache/theme-mode.
ColumnLayout {
    id: row
    spacing: 8

    readonly property string home: Quickshell.env("HOME")
    // Пока файла нет, действует режим «Из обоев» (так его считает и сам скрипт)
    readonly property string mode: {
        const m = modeFile.text().trim()
        return (m === "dark" || m === "light" || m === "custom") ? m : "wallpaper"
    }

    FileView {
        id: modeFile
        path: row.home + "/.cache/theme-mode"
        watchChanges: true
        onFileChanged: reload()
    }

    // Выбранный свой цвет
    readonly property string customColor: colorFile.text().trim() || "#7aa2f7"

    FileView {
        id: colorFile
        path: row.home + "/.cache/theme-color"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }

    // Тип палитры matugen
    readonly property string scheme: schemeFile.text().trim() || "scheme-tonal-spot"

    FileView {
        id: schemeFile
        path: row.home + "/.cache/theme-scheme"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }

    function applyScheme(name) {
        if (applier.running || row.scheme === name) return
        applier.command = ["bash", row.home + "/.config/matugen/apply-theme.sh", "scheme", name]
        applier.running = true
    }

    // Цвета палитры обоев; пока их нет, готовый набор
    property var swatches: ["#7aa2f7", "#2ac3a2", "#9ece6a", "#e0af68", "#f7768e", "#bb9af7"]

    FileView {
        id: swatchFile
        path: row.home + "/.cache/wallpaper-swatches"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const list = text().split("\n").filter(s => /^#[0-9a-fA-F]{6}$/.test(s))
            if (list.length > 0) row.swatches = Array.from(new Set(list))
        }
    }

    function applyColor(hex) {
        if (applier.running || !/^#[0-9a-fA-F]{6}$/.test(hex)) return
        applier.command = ["bash", row.home + "/.config/matugen/apply-theme.sh", "custom", hex]
        applier.running = true
    }

    Process {
        id: applier
        property string target: ""
        onExited: { colorFile.reload(); schemeFile.reload(); swatchFile.reload() }
        // apply-theme.sh переписывает Colors.qml; Quickshell следит за файлами конфига и сам перезагружается.
        // Явный Quickshell.reload(false) убран на пробу: если палитра не обновится, вернуть
    }

    function apply(target) {
        if (applier.running || row.mode === target) return
        applier.target = target
        applier.command = ["bash", row.home + "/.config/matugen/apply-theme.sh", target]
        applier.running = true
    }

    Text {
        text: "Тема"
        color: Colors.text
        font.family: Settings.uiFontFamily
        font.pixelSize: 14
        font.bold: true
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        BarChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            label: "Из обоев"
            selected: row.mode === "wallpaper"
            onClicked: row.apply("wallpaper")
        }
        BarChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            label: "Тёмная"
            selected: row.mode === "dark"
            onClicked: row.apply("dark")
        }
        BarChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            label: "Светлая"
            selected: row.mode === "light"
            onClicked: row.apply("light")
        }
    }

    Text {
        text: "Цвет всей темы"
        color: Colors.text
        font.family: Settings.uiFontFamily
        font.pixelSize: 13
    }

    Flow {
        Layout.fillWidth: true
        spacing: 8

        Repeater {
            model: row.swatches

            Rectangle {
                id: swatch
                required property string modelData
                width: 36
                height: 36
                radius: Settings.r(18)
                color: modelData
                border.width: row.mode === "custom" && row.customColor === modelData ? 3 : 1
                border.color: row.mode === "custom" && row.customColor === modelData ? Colors.text : Qt.darker(color, 1.3)

                KeyboardMouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: row.applyColor(swatch.modelData)
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true

        // Любой другой цвет: ввести #rrggbb и нажать Enter
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 28
            radius: Settings.r(8)
            color: Settings.fill
            border.width: hexInput.activeFocus ? 2 : 0
            border.color: Colors.primary

            TextInput {
                id: hexInput
                anchors.fill: parent
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                activeFocusOnTab: true
                selectByMouse: true
                maximumLength: 7
                text: row.customColor
                color: Colors.text
                font.family: Settings.uiFontFamily
                font.pixelSize: 12
                onAccepted: row.applyColor(text)
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: "«Из обоев» берёт цвета с обоев, «Тёмная» — чёрная с белым, «Светлая» — белая с чёрным. Меняет палитру, Qt-приложения, GTK и браузеры. Открытые окна могут обновиться только после перезапуска."
        wrapMode: Text.WordWrap
        color: Colors.text
        opacity: 0.7
        font.family: Settings.uiFontFamily
        font.pixelSize: 13
    }

    Text {
        text: "Палитра"
        visible: schemes.visible
        color: Colors.text
        font.family: Settings.uiFontFamily
        font.pixelSize: 13
    }

    // У «Тёмной» и «Светлой» палитра всегда чёрно-белая, поэтому выбора там нет
    GridLayout {
        id: schemes
        Layout.fillWidth: true
        visible: row.mode === "wallpaper" || row.mode === "custom"
        columns: 2
        columnSpacing: 8
        rowSpacing: 8

        Repeater {
            model: [
                { id: "scheme-tonal-spot",  label: "Спокойная" },
                { id: "scheme-content",     label: "Как источник" },
                { id: "scheme-fidelity",    label: "Точная" },
                { id: "scheme-expressive",  label: "Выразительная" },
                { id: "scheme-fruit-salad", label: "Фруктовая" },
                { id: "scheme-rainbow",     label: "Радуга" },
                { id: "scheme-neutral",     label: "Приглушённая" },
                { id: "scheme-monochrome",  label: "Монохром" }
            ]

            BarChip {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: modelData.label
                selected: row.scheme === modelData.id
                onClicked: row.applyScheme(modelData.id)
            }
        }
    }
}
