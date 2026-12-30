import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

// Блокнот с вкладками «Анекдоты» и «Заметки»: растёт из кнопки на баре (или quickshell ipc call jokes toggle).
// Клик по записи копирует её в буфер и закрывает меню, карандаш правит, крестик удаляет (вторым нажатием).
// Ctrl+Enter сохраняет, Esc отменяет правку или закрывает. Нужен wl-clipboard.
// Записи лежат в ~/.local/share/myfirstrice/ (jokes.json и notes.json), то есть вне репозитория.
Scope {
    id: root

    property bool shown: false
    property string monitor: ""
    property real anchorAt: 100000
    property real sourceStart: 0
    property real sourceLength: 0

    // Размер и прогресс раскрытия (читает и окно бара в стиле «рамка»)
    readonly property real cardWidth: 460
    readonly property real cardHeight: 540
    MenuMotion { id: motion; shown: root.shown; targetHeight: root.cardHeight }
    readonly property real progress: motion.progress
    readonly property real shownHeight: motion.shownHeight

    // Открытая вкладка: "jokes" или "notes"
    property string tab: "jokes"
    readonly property bool isNotes: tab === "notes"

    // Новые записи сверху
    property var jokes: []
    property var notes: []
    readonly property var entries: isNotes ? notes : jokes
    property string query: ""
    // Черновик не сбрасывается при закрытии: случайный клик мимо не стирает набранное
    property string draft: ""
    // Номер правимой записи в entries, -1 — пишем новую
    property int editing: -1
    // Черновик и правка скрытой вкладки: у каждой они свои
    property var stash: ({ draft: "", editing: -1 })
    // Номер записи, ждущей подтверждения удаления
    property int confirming: -1
    // Непусто — файл вкладки не прочитался, и записывать поверх него нельзя
    property string jokesError: ""
    property string notesError: ""
    readonly property string error: isNotes ? notesError : jokesError

    // Для списка: { text, pos: номер в entries }
    readonly property var filtered: {
        const q = query.trim().toLowerCase()
        return entries.map((t, i) => ({ text: t, pos: i }))
                    .filter(e => q === "" || e.text.toLowerCase().indexOf(q) !== -1)
    }

    // Текст в поле ввода поменяли из кода (начали или закончили правку)
    signal draftReset()

    function open(monitorName) {
        monitor = monitorName
        query = ""
        confirming = -1
        shown = true
    }

    function toggle(monitorName, centerX, srcX, srcWidth) {
        if (shown && monitor === monitorName) {
            shown = false
            return
        }
        if (centerX !== undefined) anchorAt = centerX
        sourceStart = srcX ?? 0
        sourceLength = srcWidth ?? 0
        open(monitorName)
    }

    function switchTab(name) {
        if (name === tab) return
        const saved = stash
        stash = { draft: draft, editing: editing }
        tab = name
        draft = saved.draft
        editing = saved.editing
        confirming = -1
        draftReset()
    }

    function save() {
        const t = draft.trim()
        if (t === "" || error !== "") return
        const list = entries.slice()
        if (editing >= 0) list[editing] = t
        else list.unshift(t)
        write(list)
        cancel()
    }

    function edit(pos) {
        editing = pos
        confirming = -1
        draft = entries[pos]
        draftReset()
    }

    function cancel() {
        editing = -1
        draft = ""
        draftReset()
    }

    function remove(pos) {
        if (error !== "") return
        if (confirming !== pos) {
            confirming = pos
            return
        }
        confirming = -1
        const list = entries.slice()
        list.splice(pos, 1)
        if (editing === pos) cancel()
        else if (editing > pos) editing--
        write(list)
    }

    function copy(text) {
        Quickshell.execDetached(["wl-copy", "--", text])
        shown = false
    }

    function write(list) {
        const json = JSON.stringify(list, null, 2) + "\n"
        if (isNotes) {
            notes = list
            notesStore.setText(json)
        } else {
            jokes = list
            jokesStore.setText(json)
        }
    }

    // Разбирает содержимое файла; null — файл повреждён
    function parse(raw) {
        try {
            const data = raw.trim() === "" ? [] : JSON.parse(raw)
            return Array.isArray(data) ? data.filter(x => typeof x === "string") : null
        } catch (e) {
            return null
        }
    }

    readonly property string dir: Quickshell.env("HOME") + "/.local/share/myfirstrice"
    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", dir])

    FileView {
        id: jokesStore
        path: root.dir + "/jokes.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const list = root.parse(text())
            if (list !== null) root.jokes = list
            root.jokesError = list !== null ? "" : "Файл jokes.json повреждён: исправьте его, чтобы не потерять записи"
        }
        // Файла ещё нет — это нормально, любая другая ошибка запрещает запись
        onLoadFailed: err => {
            if (err !== FileViewError.FileNotFound) root.jokesError = "Не удалось прочитать jokes.json"
        }
    }

    FileView {
        id: notesStore
        path: root.dir + "/notes.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const list = root.parse(text())
            if (list !== null) root.notes = list
            root.notesError = list !== null ? "" : "Файл notes.json повреждён: исправьте его, чтобы не потерять записи"
        }
        // Файла ещё нет — это нормально, любая другая ошибка запрещает запись
        onLoadFailed: err => {
            if (err !== FileViewError.FileNotFound) root.notesError = "Не удалось прочитать notes.json"
        }
    }

    IpcHandler {
        target: "jokes"
        function toggle(): void {
            root.toggle(Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? "")
        }
    }

    // Курсор ушёл на другой монитор: закрываем меню
    Connections {
        target: Hyprland
        function onFocusedMonitorChanged() {
            if (root.shown && Hyprland.focusedMonitor && Hyprland.focusedMonitor.name !== root.monitor)
                root.shown = false
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            readonly property bool isTarget: root.monitor === modelData.name

            visible: card.active
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "rice-menu"
            WlrLayershell.keyboardFocus: (root.shown && isTarget) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            function focusInput() {
                input.text = root.draft
                input.forceActiveFocus()
                input.cursorPosition = input.length
            }

            Connections {
                target: root
                function onShownChanged() {
                    if (root.shown && win.isTarget) {
                        search.text = ""
                        win.focusInput()
                    }
                }
                function onDraftReset() { if (win.isTarget) win.focusInput() }
            }

            // Клик вне меню закрывает его
            MouseArea {
                anchors.fill: parent
                onClicked: root.shown = false
            }

            MorphCard {
                id: card
                visible: win.isTarget
                shown: root.shown
                anchorAt: root.anchorAt
                sourceStart: root.sourceStart
                sourceLength: root.sourceLength
                blob: Settings.blob
                externalProgress: root.progress
                openWidth: root.cardWidth
                openHeight: Settings.blob ? root.shownHeight : root.cardHeight

                ColumnLayout {
                    x: 16
                    y: 16
                    width: root.cardWidth - 32
                    height: root.cardHeight - 32
                    spacing: 10

                    // Вкладки
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: ["jokes", "notes"]

                            Rectangle {
                                id: tabButton
                                required property string modelData
                                readonly property int count: (modelData === "notes" ? root.notes : root.jokes).length
                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                radius: Settings.r(999)
                                color: root.tab === modelData ? Settings.fillActive
                                     : tabMouse.containsMouse ? Settings.fillHover : Settings.fill

                                Text {
                                    anchors.centerIn: parent
                                    text: (tabButton.modelData === "notes" ? "Заметки" : "Анекдоты")
                                        + (tabButton.count > 0 ? "  ·  " + tabButton.count : "")
                                    color: Colors.text
                                    font.family: Settings.uiFontFamily
                                    font.pixelSize: 13
                                    font.bold: root.tab === tabButton.modelData
                                }
                                MouseArea {
                                    id: tabMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.switchTab(tabButton.modelData)
                                }
                            }
                        }
                    }

                    // Поле ввода нового или правимого анекдота
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 110
                        radius: Settings.r(14)
                        color: Settings.fill

                        ScrollView {
                            anchors.fill: parent
                            anchors.margins: 4

                            TextArea {
                                id: input
                                background: null
                                wrapMode: TextEdit.Wrap
                                textFormat: TextEdit.PlainText
                                color: Colors.text
                                placeholderText: root.isNotes ? "Новая заметка" : "Новый анекдот"
                                placeholderTextColor: Qt.alpha(Colors.text, 0.5)
                                font.family: Settings.uiFontFamily
                                font.pixelSize: 14
                                onTextChanged: if (win.isTarget) root.draft = text
                                Keys.onEscapePressed: {
                                    if (root.editing >= 0) root.cancel()
                                    else root.shown = false
                                }
                                Keys.onPressed: event => {
                                    if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                            && (event.modifiers & Qt.ControlModifier)) {
                                        root.save()
                                        event.accepted = true
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: "Ctrl+Enter: сохранить"
                            color: Colors.text
                            opacity: 0.5
                            font.family: Settings.uiFontFamily
                            font.pixelSize: 11
                        }

                        Repeater {
                            model: [{ label: "Отмена", act: "cancel" }, { label: "Сохранить", act: "save" }]

                            Rectangle {
                                id: button
                                required property var modelData
                                visible: modelData.act === "save" || root.editing >= 0
                                Layout.preferredWidth: 96
                                Layout.preferredHeight: 28
                                radius: Settings.r(999)
                                color: buttonMouse.containsMouse ? Settings.fillHover : Settings.fill
                                opacity: modelData.act === "save" && root.draft.trim() === "" ? 0.4 : 1

                                Text {
                                    anchors.centerIn: parent
                                    text: button.modelData.label
                                    color: Colors.text
                                    font.family: Settings.uiFontFamily
                                    font.pixelSize: 12
                                }
                                MouseArea {
                                    id: buttonMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: button.modelData.act === "save" ? root.save() : root.cancel()
                                }
                            }
                        }
                    }

                    // Поиск
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        radius: Settings.r(999)
                        color: Settings.fill

                        TextField {
                            id: search
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            background: null
                            color: Colors.text
                            placeholderText: "Поиск"
                            placeholderTextColor: Qt.alpha(Colors.text, 0.5)
                            font.family: Settings.uiFontFamily
                            font.pixelSize: 13
                            verticalAlignment: TextInput.AlignVCenter
                            onTextChanged: if (win.isTarget) {
                                root.query = text
                                root.confirming = -1
                            }
                            Keys.onEscapePressed: root.shown = false
                        }
                    }

                    ListView {
                        id: list
                        ScrollBar.vertical: ThinScrollBar {}
                        acceptedButtons: Qt.NoButton
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 4
                        model: root.filtered
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            width: list.width - 14
                            height: Math.max(56, joke.implicitHeight + 20)
                            radius: Settings.r(12)
                            color: root.editing === modelData.pos ? Settings.fillActive
                                 : rowMouse.containsMouse ? Settings.fillHover
                                 : Settings.fill

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.copy(row.modelData.text)
                            }

                            Text {
                                id: joke
                                anchors.left: parent.left
                                anchors.right: actions.left
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 12
                                anchors.rightMargin: 8
                                text: row.modelData.text
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                maximumLineCount: 8
                                elide: Text.ElideRight
                                color: Colors.text
                                font.family: Settings.uiFontFamily
                                font.pixelSize: 13
                            }

                            Column {
                                id: actions
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.rightMargin: 8
                                spacing: 2

                                Repeater {
                                    model: ["edit", "remove"]

                                    Rectangle {
                                        id: action
                                        required property string modelData
                                        readonly property bool danger: modelData === "remove" && root.confirming === row.modelData.pos
                                        width: 24
                                        height: 24
                                        radius: Settings.r(12)
                                        color: danger || (actionMouse.containsMouse && modelData === "remove") ? Colors.errorContainer
                                             : actionMouse.containsMouse ? Settings.fillActive : "transparent"

                                        Text {
                                            anchors.centerIn: parent
                                            text: action.modelData === "edit" ? "\uf040" : action.danger ? "\uf1f8" : "\uf00d"
                                            color: Colors.text
                                            font.family: "Symbols Nerd Font"
                                            font.pixelSize: 12
                                        }
                                        MouseArea {
                                            id: actionMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: action.modelData === "edit" ? root.edit(row.modelData.pos)
                                                                                    : root.remove(row.modelData.pos)
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: root.filtered.length === 0 && root.error === ""
                            text: root.query.trim() !== "" ? "Ничего не найдено" : root.isNotes ? "Заметок пока нет" : "Пока ни одного анекдота"
                            color: Colors.text
                            opacity: 0.6
                            font.family: Settings.uiFontFamily
                            font.pixelSize: 13
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.error !== "" ? root.error : "Клик по записи копирует её"
                        wrapMode: Text.WordWrap
                        horizontalAlignment: Text.AlignHCenter
                        color: root.error !== "" ? Colors.error : Colors.text
                        opacity: root.error !== "" ? 1 : 0.5
                        font.family: Settings.uiFontFamily
                        font.pixelSize: 11
                    }
                }
            }
        }
    }
}
