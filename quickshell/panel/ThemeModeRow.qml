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

    function applyColor(hex) {
        if (applier.running || !/^#[0-9a-fA-F]{6}$/.test(hex)) return
        applier.command = ["bash", row.home + "/.config/matugen/apply-theme.sh", "custom", hex]
        applier.running = true
    }

    Process {
        id: applier
        property string target: ""
        onExited: colorFile.reload()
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
        text: "Свой цвет темы"
        color: Colors.text
        font.family: Settings.uiFontFamily
        font.pixelSize: 13
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Repeater {
            model: ["#7aa2f7", "#2ac3a2", "#9ece6a", "#e0af68", "#f7768e", "#bb9af7"]

            Rectangle {
                id: swatch
                required property string modelData
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: Settings.r(14)
                color: modelData
                border.width: row.mode === "custom" && row.customColor === modelData ? 3 : 0
                border.color: Colors.text

                KeyboardMouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: row.applyColor(swatch.modelData)
                }
            }
        }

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
}
