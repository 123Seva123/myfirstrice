import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

Flickable {
    id: tab
    signal closeRequested()
    ScrollBar.vertical: ThinScrollBar {}
    acceptedButtons: Qt.NoButton
    clip: true
    contentWidth: width
    contentHeight: content.implicitHeight
    boundsBehavior: Flickable.StopAtBounds

    readonly property string home: Quickshell.env("HOME")
    readonly property string scripts: home + "/.config/quickshell/scripts"
    readonly property string cachePath: (Quickshell.env("XDG_CACHE_HOME") || (home + "/.cache")) + "/myfirstrice/updates.json"
    property var report: ({})
    property string status: "Нажми «Проверить», чтобы узнать состояние"
    property bool busy: false

    FileView {
        id: cache
        path: tab.cachePath
        printErrors: false
        watchChanges: true
        onLoaded: tab.readReport(text())
        onFileChanged: reload()
    }

    Process {
        id: checker
        command: ["python3", tab.scripts + "/updates.py", "check"]
        stdout: StdioCollector {
            onStreamFinished: tab.readReport(text)
        }
        onExited: code => {
            tab.busy = false
            if (code !== 0 && tab.status === "Проверка выполняется…")
                tab.status = "Проверка завершилась с ошибкой"
        }
    }

    Process {
        id: riceUpdater
        command: ["python3", tab.scripts + "/updates.py", "rice"]
        stdout: StdioCollector {
            onStreamFinished: tab.readReport(text)
        }
        onExited: code => {
            tab.busy = false
            if (code !== 0 && tab.status === "Обновление райса выполняется…")
                tab.status = "Обновление райса не выполнено"
        }
    }

    function readReport(raw) {
        try {
            const parsed = JSON.parse(raw)
            if (!parsed.rice || !parsed.system) return
            report = parsed
            status = parsed.rice.message || parsed.system.message || "Готово"
        } catch (e) {
            console.log("updates: invalid report", e)
        }
    }

    function check() {
        if (busy) return
        busy = true
        status = "Проверка выполняется…"
        checker.running = true
    }

    function updateRice() {
        if (busy) return
        busy = true
        status = "Обновление райса выполняется…"
        riceUpdater.running = true
    }

    function updateSystem() {
        status = "Открыл обновление системы в терминале"
        Quickshell.execDetached([tab.scripts + "/run-in-terminal.sh", "--updates", "python3", tab.scripts + "/updates.py", "system"])
        closeRequested()
    }

    function riceAvailable() { return Number(report.rice?.available ?? 0) > 0 }
    function packageAvailable() { return Number(report.system?.available ?? 0) > 0 }
    function packageCount(value) { return value === null || value === undefined ? "—" : String(value) }

    ColumnLayout {
        id: content
        width: tab.width - 14
        spacing: 12

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 66
            radius: Settings.r(16)
            color: Settings.fillActive
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 3
                Text {
                    Layout.fillWidth: true
                    text: tab.status
                    color: Colors.text
                    font.family: Settings.uiFontFamily
                    font.pixelSize: 13
                    font.bold: true
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    text: report.checkedAt ? "Последняя проверка: " + Qt.formatDateTime(new Date(report.checkedAt * 1000), "dd.MM.yyyy HH:mm") : ""
                    color: Colors.text
                    opacity: 0.6
                    font.family: Settings.uiFontFamily
                    font.pixelSize: 11
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            UpdateButton {
                Layout.fillWidth: true
                label: tab.busy ? "Проверяем…" : "Проверить"
                accent: false
                enabled: !tab.busy
                onClicked: tab.check()
            }
            UpdateButton {
                Layout.fillWidth: true
                label: "Обновить райс"
                accent: tab.riceAvailable()
                enabled: !tab.busy && tab.riceAvailable() && !Boolean(tab.report.rice?.blocked)
                onClicked: tab.updateRice()
            }
        }

        Text {
            text: "Райс"
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 14
            font.bold: true
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            radius: Settings.r(14)
            color: Settings.fill
            Text {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                verticalAlignment: Text.AlignVCenter
                text: report.rice ? (report.rice.available > 0 ? "Доступно обновлений: " + report.rice.available : (report.rice.message || "Нет данных")) : "Проверка ещё не выполнялась"
                color: report.rice?.error ? Colors.error : Colors.text
                font.family: Settings.uiFontFamily
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }

        Text {
            text: "Система"
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 14
            font.bold: true
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 72
            radius: Settings.r(14)
            color: Settings.fill
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: report.system ? "Официальные: " + packageCount(report.system.official) + "   AUR: " + packageCount(report.system.aur) : "Проверка ещё не выполнялась"
                    color: Colors.text
                    font.family: Settings.uiFontFamily
                    font.pixelSize: 12
                }
                Text {
                    Layout.fillWidth: true
                    text: report.system?.message || ""
                    color: report.system?.error ? Colors.error : Colors.text
                    opacity: report.system?.error ? 1 : 0.65
                    font.family: Settings.uiFontFamily
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }
        }
        UpdateButton {
            Layout.fillWidth: true
            label: "Обновить пакеты в терминале"
            accent: packageAvailable()
            enabled: !tab.busy
            onClicked: tab.updateSystem()
        }

        Text {
            Layout.fillWidth: true
            text: "Системные пакеты обновляются в обычном терминале: pacman сам покажет список и попросит подтверждение. Перед обновлением райса локальные изменения временно сохраняются и возвращаются после fast-forward; при конфликте они остаются в Git stash для ручного разрешения."
            wrapMode: Text.WordWrap
            color: Colors.text
            opacity: 0.65
            font.family: Settings.uiFontFamily
            font.pixelSize: 11
        }

        Text {
            text: "Автопроверка"
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 14
            font.bold: true
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            UpdateButton {
                Layout.fillWidth: true
                label: Settings.updateAutoCheck ? "Включена" : "Выключена"
                accent: Settings.updateAutoCheck
                onClicked: Settings.updateAutoCheck = !Settings.updateAutoCheck
            }
            UpdateButton {
                Layout.fillWidth: true
                label: Settings.updateAutoRice ? "Райс тоже" : "Только проверка"
                accent: Settings.updateAutoRice
                onClicked: Settings.updateAutoRice = !Settings.updateAutoRice
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text { text: "Период"; color: Colors.text; font.family: Settings.uiFontFamily; font.pixelSize: 12 }
            Repeater {
                model: [ { id: "daily", label: "День" }, { id: "weekly", label: "Неделя" } ]
                UpdateButton {
                    required property var modelData
                    Layout.fillWidth: true
                    label: modelData.label
                    accent: Settings.updateInterval === modelData.id
                    onClicked: Settings.updateInterval = modelData.id
                }
            }
        }
        Item { Layout.fillHeight: true }
    }

    component UpdateButton: Rectangle {
        property string label: ""
        property bool accent: false
        signal clicked()
        implicitHeight: 36
        radius: Settings.r(999)
        color: accent ? Colors.primary : (mouse.containsMouse ? Settings.fillHover : Settings.fill)
        opacity: enabled ? 1 : 0.45
        Text {
            anchors.centerIn: parent
            text: parent.label
            color: parent.accent ? Colors.textOnPrimary : Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 12
            font.bold: true
        }
        KeyboardMouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: parent.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }
}
