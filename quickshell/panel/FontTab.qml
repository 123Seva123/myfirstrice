import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

// Выбор шрифта во всей системе: интерфейс (бар, панель, GTK) или моноширинный (терминал).
// Клик по шрифту сразу применяет его: бар и панель меняются мгновенно,
// остальное пишет scripts/set-font.sh.
ColumnLayout {
    id: tab
    spacing: 12

    // "ui" или "mono"
    property string role: "ui"
    property var uiFonts: []
    property var monoFonts: []

    readonly property string scripts: Quickshell.env("HOME") + "/.config/quickshell/scripts"
    readonly property var fonts: role === "mono" ? monoFonts : uiFonts
    readonly property string current: role === "mono" ? Settings.monoFont : Settings.uiFont

    function apply(family) {
        if (tab.role === "mono") Settings.monoFont = family
        else Settings.uiFont = family
        Quickshell.execDetached([tab.scripts + "/set-font.sh", tab.role, family])
    }

    // Раскрытые папки: ключ -> true
    property var openFolders: ({})
    // Строки списка: папки, шрифты в раскрытых папках и одиночные шрифты
    readonly property var rows: buildRows(tab.fonts, tab.openFolders)

    // В какую папку класть шрифт. Варианты одного семейства ("JetBrains Mono",
    // "JetBrainsMono Nerd Font Propo") дают один ключ
    function folderOf(family) {
        for (const big of ["Noto", "IBM Plex"])
            if (family.startsWith(big + " ")) return { key: big.toLowerCase().replace(/ /g, ""), title: big }
        const title = family.replace(/ (Nerd Font|NF|NFM|NFP)( (Mono|Propo))?$/, "")
        return { key: title.toLowerCase().replace(/ /g, ""), title: title }
    }

    function buildRows(fonts, open) {
        const groups = new Map()
        for (const family of fonts) {
            const f = folderOf(family)
            if (!groups.has(f.key)) groups.set(f.key, { title: f.title, items: [] })
            groups.get(f.key).items.push(family)
        }
        const out = [], loose = []
        // сначала папки по алфавиту, под ними одиночные шрифты
        const sorted = Array.from(groups).sort((a, b) => a[1].title.localeCompare(b[1].title))
        for (const [key, g] of sorted) {
            // ради одного шрифта папку не заводим
            if (g.items.length === 1) {
                loose.push({ folder: false, name: g.items[0], key: "" })
                continue
            }
            out.push({ folder: true, name: g.title, key: key, count: g.items.length })
            if (open[key])
                for (const family of g.items) out.push({ folder: false, name: family, key: key })
        }
        return out.concat(loose)
    }

    // Раскрывает или сворачивает папку, выбор остаётся на её заголовке
    function setOpen(key, value) {
        const y = list.contentY
        const open = Object.assign({}, tab.openFolders)
        open[key] = value
        tab.openFolders = open
        const i = tab.rows.findIndex(r => r.folder && r.key === key)
        list.forceLayout()
        list.contentY = y
        list.currentIndex = i
        list.positionViewAtIndex(i, ListView.Contain)
    }

    // Enter или щелчок по строке
    function activate(i) {
        const r = tab.rows[i]
        if (!r) return
        if (r.folder) setOpen(r.key, !tab.openFolders[r.key])
        else tab.apply(r.name)
    }

    // Прокручивает список к выбранному шрифту, раскрывая его папку
    function scrollToCurrent() {
        if (tab.fonts.indexOf(tab.current) < 0) return
        const open = Object.assign({}, tab.openFolders)
        open[folderOf(tab.current).key] = true
        tab.openFolders = open
        const i = tab.rows.findIndex(r => !r.folder && r.name === tab.current)
        list.forceLayout()
        list.currentIndex = i
        list.positionViewAtIndex(i, ListView.Center)
    }

    onFontsChanged: Qt.callLater(tab.scrollToCurrent)

    Process {
        command: [tab.scripts + "/list-fonts.sh", "ui"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try { tab.uiFonts = JSON.parse(text) }
                catch (e) { console.log("parse error:", e) }
            }
        }
    }

    Process {
        command: [tab.scripts + "/list-fonts.sh", "mono"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try { tab.monoFonts = JSON.parse(text) }
                catch (e) { console.log("parse error:", e) }
            }
        }
    }

    // Переключатель: какой шрифт меняем
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Repeater {
            model: [
                { id: "ui",   label: "Интерфейс" },
                { id: "mono", label: "Моноширинный" }
            ]

            Rectangle {
                id: chip
                required property var modelData
                readonly property bool selected: tab.role === modelData.id

                Layout.fillWidth: true
                Layout.preferredHeight: 36
                radius: Settings.r(999)
                color: selected ? Colors.primary
                     : chipMouse.containsMouse ? Settings.fillHover
                     : Settings.fill
                border.width: 0

                Text {
                    anchors.centerIn: parent
                    text: chip.modelData.label
                    color: chip.selected ? Colors.textOnPrimary : Colors.text
                    font.family: Settings.uiFontFamily
                    font.pixelSize: 13
                }
                KeyboardMouseArea {
                    id: chipMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: tab.role = chip.modelData.id
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: tab.role === "mono"
            ? "Терминал (kitty) и моноширинный шрифт GTK"
            : "Бар, панель и GTK-приложения"
        color: Colors.text
        opacity: 0.6
        font.family: Settings.uiFontFamily
        font.pixelSize: 12
        wrapMode: Text.WordWrap
    }

    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 2
        model: tab.rows
        activeFocusOnTab: true
        highlightMoveDuration: 0
        Keys.onReturnPressed: tab.activate(currentIndex)
        Keys.onEnterPressed: tab.activate(currentIndex)
        Keys.onSpacePressed: tab.activate(currentIndex)
        // вправо раскрывает папку, влево сворачивает (и изнутри неё тоже)
        Keys.onRightPressed: event => {
            const r = tab.rows[currentIndex]
            if (r && r.folder && !tab.openFolders[r.key]) tab.setOpen(r.key, true)
            else event.accepted = false
        }
        Keys.onLeftPressed: event => {
            const r = tab.rows[currentIndex]
            if (r && r.key && tab.openFolders[r.key]) tab.setOpen(r.key, false)
            else event.accepted = false
        }
        boundsBehavior: Flickable.StopAtBounds

        ScrollBar.vertical: ThinScrollBar {}
        acceptedButtons: Qt.NoButton   // мышью листаем колесом и полосой, не перетаскиванием

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool folder: modelData.folder
            readonly property bool nested: !folder && modelData.key !== ""
            readonly property bool selected: !folder && modelData.name === tab.current

            // справа оставляем место под полосу прокрутки
            width: ListView.view.width - 14
            height: 40
            radius: Settings.r(12)
            color: selected ? Colors.primary
                 : mouse.containsMouse ? Settings.fillHover
                 : "transparent"
            border.width: ListView.isCurrentItem && list.activeFocus ? 2 : 0
            border.color: Colors.text

            // Название набрано самим шрифтом, чтобы сразу видеть, как он выглядит
            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: row.nested ? 32 : 12
                anchors.rightMargin: 12
                text: !row.folder ? row.modelData.name
                    : (tab.openFolders[row.modelData.key] ? "▾  " : "▸  ")
                      + row.modelData.name + "  (" + row.modelData.count + ")"
                color: row.selected ? Colors.textOnPrimary : Colors.text
                font.family: row.folder ? Settings.uiFontFamily : row.modelData.name
                font.bold: row.folder
                font.pixelSize: 15
                elide: Text.ElideRight
            }

            KeyboardMouseArea {
                id: mouse
                keyboardEnabled: false
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { list.currentIndex = row.index; tab.activate(row.index) }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: tab.fonts.length === 0
            text: "Шрифты не найдены"
            color: Colors.text
            opacity: 0.5
            font.family: Settings.uiFontFamily
            font.pixelSize: 14
        }
    }
}
