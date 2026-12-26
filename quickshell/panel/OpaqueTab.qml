import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import ".."

// Приложения без прозрачности и размытия. Список хранится в ~/.config/hypr/opaque-apps,
// меняет его scripts/set-opaque.sh, применяет hypr/conf/rules.lua.
ColumnLayout {
    id: tab
    spacing: 10

    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    property var apps: ["discord", "vesktop"]
    // Классы открытых окон, которых ещё нет в списке
    property var openClasses: []
    readonly property var candidates: openClasses.filter(c => !apps.some(a => a.toLowerCase() === c.toLowerCase()))

    function change(action, name) {
        const value = name.trim()
        if (value === "" || writer.running) return
        writer.command = ["bash", tab.config + "/quickshell/scripts/set-opaque.sh", action, value]
        writer.running = true
    }

    Process {
        id: writer
        // Если файл только что создан, наблюдатель его ещё не видит
        onExited: listFile.reload()
    }

    FileView {
        id: listFile
        path: tab.config + "/hypr/opaque-apps"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: tab.apps = text().split("\n").filter(s => s !== "")
    }

    Process {
        command: ["hyprctl", "clients", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    tab.openClasses = Array.from(new Set(JSON.parse(text).map(c => c.class).filter(c => c))).sort()
                } catch (e) { console.log("parse error:", e) }
            }
        }
    }

    component Heading: Text {
        color: Colors.text
        font.family: Settings.uiFontFamily
        font.pixelSize: 13
        font.bold: true
    }

    component AppRow: Rectangle {
        id: appRow
        property string name: ""
        property string action: ""
        Layout.fillWidth: true
        Layout.preferredHeight: 34
        radius: Settings.r(12)
        color: mouse.containsMouse ? Settings.fillHover : Settings.fill

        Text {
            anchors.verticalCenter: parent.verticalCenter
            x: 12
            width: parent.width - 120
            elide: Text.ElideRight
            text: appRow.name
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 13
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: 12
            text: appRow.action === "add" ? "Добавить" : "Убрать"
            color: Colors.primary
            font.family: Settings.uiFontFamily
            font.pixelSize: 12
        }
        KeyboardMouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tab.change(appRow.action, appRow.name)
        }
    }

    Heading { text: "Без прозрачности и размытия" }
    Repeater {
        model: tab.apps
        AppRow {
            required property string modelData
            name: modelData
            action: "remove"
        }
    }

    Heading { text: "Открытые окна"; visible: tab.candidates.length > 0 }
    Repeater {
        model: tab.candidates
        AppRow {
            required property string modelData
            name: modelData
            action: "add"
        }
    }

    Heading { text: "Добавить по классу окна (Enter)" }
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 34
        radius: Settings.r(12)
        color: Settings.fill
        border.width: input.activeFocus ? 2 : 0
        border.color: Colors.primary

        TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            verticalAlignment: TextInput.AlignVCenter
            activeFocusOnTab: true
            selectByMouse: true
            clip: true
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 13
            onAccepted: {
                tab.change("add", text)
                text = ""
            }
        }
    }

    Item { Layout.fillHeight: true }
}
