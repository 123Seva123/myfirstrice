import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

// Настройки бара: форма, положение (сверху, снизу, слева или справа), отступы, стиль (сплошной или острова) и размер. Кнопка с логотипом — в «Модули бара» (плитка «Лого»).
// Рабочие столы, часы, CPU и память настраиваются на страницах своих модулей (клик по модулю на баре в режиме редактирования).
// Всё сохраняется в Settings (settings.json), бар меняется сразу.
Flickable {
    id: tab
    ScrollBar.vertical: ThinScrollBar {}
    acceptedButtons: Qt.NoButton   // мышью листаем колесом и полосой, не перетаскиванием
    clip: true
    contentWidth: width
    contentHeight: col.implicitHeight
    boundsBehavior: Flickable.StopAtBounds

    ColumnLayout {
        id: col
        width: tab.width - 14
        spacing: 16

        Text {
            text: "Форма бара"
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
                label: "Скруглённый"
                selected: Settings.barRounded
                onClicked: Settings.barRounded = true
            }
            BarChip {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: "Прямой"
                selected: !Settings.barRounded
                onClicked: Settings.barRounded = false
            }
        }

        Text {
            text: "Положение бара"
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
                label: "Сверху"
                selected: !Settings.atBottom && !Settings.vertical
                onClicked: Settings.barPosition = "top"
            }
            BarChip {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: "Снизу"
                selected: Settings.atBottom
                onClicked: Settings.barPosition = "bottom"
            }
            BarChip {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: "Слева"
                selected: Settings.atLeft
                onClicked: Settings.barPosition = "left"
            }
            BarChip {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: "Справа"
                selected: Settings.atRight
                onClicked: Settings.barPosition = "right"
            }
        }

        Text {
            text: "Отступы бара"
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
                label: "Плавающий"
                selected: !Settings.barAttached
                onClicked: Settings.barAttached = false
            }
            BarChip {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: "К краям экрана"
                selected: Settings.barAttached
                onClicked: Settings.barAttached = true
            }
        }

        Text {
            Layout.fillWidth: true
            text: "«К краям экрана»: бар занимает всю кромку экрана без отступов. У «Островов» он прижимает их к краю, а скругляются только углы с другой стороны."
            wrapMode: Text.WordWrap
            color: Colors.text
            opacity: 0.7
            font.family: Settings.uiFontFamily
            font.pixelSize: 13
        }

        Text {
            text: "Стиль бара"
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 14
            font.bold: true
        }

        // «Сплошной» — одна общая подложка; «Острова» — отдельная «таблетка» на левую, центральную и правую часть
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: [
                    { id: "solid",   label: "Сплошной" },
                    { id: "islands", label: "Острова" },
                    { id: "frame",   label: "Рамка" }
                ]

                Rectangle {
                    id: styleChip
                    required property var modelData
                    readonly property bool selected: Settings.barStyle === modelData.id

                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: Settings.r(999)
                    color: selected ? Colors.primary
                         : styleMouse.containsMouse ? Settings.fillHover
                         : Settings.fill
                    border.width: 0

                    Text {
                        anchors.centerIn: parent
                        text: styleChip.modelData.label
                        color: styleChip.selected ? Colors.textOnPrimary : Colors.text
                        font.family: Settings.uiFontFamily
                        font.pixelSize: 13
                    }
                    KeyboardMouseArea {
                        id: styleMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Settings.barStyle = styleChip.modelData.id
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: "«Рамка»: бар становится стороной рамки экрана, а меню вырастают из неё одной формой. «Скруглённый» тогда скругляет углы рамки, «Плавающий» даёт бару отступ с обеих сторон. Пока так вырастает только меню значков (интернет, звук, уведомления), остальные меню открываются как раньше."
            wrapMode: Text.WordWrap
            color: Colors.text
            opacity: 0.7
            font.family: Settings.uiFontFamily
            font.pixelSize: 13
        }

        // Только в стиле «Рамка»: толщина рамки на остальных трёх сторонах экрана
        Text {
            visible: Settings.blob
            text: "Толщина рамки"
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 14
            font.bold: true
        }

        RowLayout {
            visible: Settings.blob
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: [
                    { px: 0,  label: "Нет" },
                    { px: 4,  label: "Тонкая" },
                    { px: 8,  label: "Средняя" },
                    { px: 14, label: "Толстая" }
                ]

                BarChip {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    label: modelData.label
                    selected: Settings.blobBorder === modelData.px
                    onClicked: Settings.blobBorder = modelData.px
                }
            }
        }

        Text {
            visible: Settings.blob
            Layout.fillWidth: true
            text: "Рамка вокруг экрана с трёх сторон без бара. Окна приложений не заезжают под неё. «Нет»: остаются только бар и скруглённые углы."
            wrapMode: Text.WordWrap
            color: Colors.text
            opacity: 0.7
            font.family: Settings.uiFontFamily
            font.pixelSize: 13
        }

        Text {
            visible: !Settings.blob
            text: "Жидкое стекло"
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 14
            font.bold: true
        }

        RowLayout {
            visible: !Settings.blob
            Layout.fillWidth: true
            spacing: 8

            BarChip {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: "Выключено"
                selected: !Settings.barGlass
                onClicked: Settings.barGlass = false
            }
            BarChip {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: "Включено"
                selected: Settings.barGlass
                onClicked: Settings.barGlass = true
            }
        }

        RowLayout {
            visible: Settings.glass
            Layout.fillWidth: true
            spacing: 8

            BarChip {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: "Прозрачное"
                selected: Settings.glassBlur === 0
                onClicked: Settings.glassBlur = 0
            }
            BarChip {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: "Матовое"
                selected: Settings.glassBlur > 0
                onClicked: Settings.glassBlur = 60
            }
        }

        GlassSlider {
            visible: Settings.glass
            Layout.fillWidth: true
            title: "Преломление"
            value: Settings.glassRefraction
            onMoved: v => Settings.glassRefraction = v
        }
        GlassSlider {
            visible: Settings.glass
            Layout.fillWidth: true
            title: "Размытие"
            value: Settings.glassBlur
            onMoved: v => Settings.glassBlur = v
        }
        GlassSlider {
            visible: Settings.glass
            Layout.fillWidth: true
            title: "Цвет темы"
            value: Settings.glassTint
            onMoved: v => Settings.glassTint = v
        }

        Text {
            visible: Settings.glass
            Layout.fillWidth: true
            text: "Стекло остаётся в тех же местах и не меняет цветовую тему. «Прозрачное» убирает размытие, «Матовое» включает его; точную силу можно настроить ползунком. Преломление и тонировка настраиваются отдельно. Окна под баром не захватываются, меню размывают окна средствами Hyprland."
            wrapMode: Text.WordWrap
            color: Colors.text
            opacity: 0.7
            font.family: Settings.uiFontFamily
            font.pixelSize: 13
        }

        Text {
            text: "Размер бара"
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 14
            font.bold: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: [
                    { id: "small",  label: "Маленький" },
                    { id: "medium", label: "Средний" },
                    { id: "large",  label: "Большой" }
                ]

                Rectangle {
                    id: sizeChip
                    required property var modelData
                    readonly property bool selected: Settings.barSize === modelData.id

                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: Settings.r(999)
                    color: selected ? Colors.primary
                         : sizeMouse.containsMouse ? Settings.fillHover
                         : Settings.fill
                    border.width: 0

                    Text {
                        anchors.centerIn: parent
                        text: sizeChip.modelData.label
                        color: sizeChip.selected ? Colors.textOnPrimary : Colors.text
                        font.family: Settings.uiFontFamily
                        font.pixelSize: 13
                    }
                    KeyboardMouseArea {
                        id: sizeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Settings.barSize = sizeChip.modelData.id
                    }
                }
            }
        }

        Text {
            text: "Зоны бара"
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
                label: "Две"
                selected: Settings.barZones === 2
                onClicked: Settings.barZones = 2
            }
            BarChip {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: "Три"
                selected: Settings.barZones !== 2
                onClicked: Settings.barZones = 3
            }
        }

        Text {
            Layout.fillWidth: true
            text: "«Две»: только начало и конец бара, элементы из центра переходят в конец первой зоны. Если после этого не менять расположение, «Три» вернёт их в центр."
            wrapMode: Text.WordWrap
            color: Colors.text
            opacity: 0.7
            font.family: Settings.uiFontFamily
            font.pixelSize: 13
        }

        Text {
            text: "Расположение элементов"
            color: Colors.text
            font.family: Settings.uiFontFamily
            font.pixelSize: 14
            font.bold: true
        }

        Text {
            Layout.fillWidth: true
            text: "Перетаскивайте элементы прямо в баре из зоны в зону и меняйте их порядок."
            wrapMode: Text.WordWrap
            color: Colors.text
            opacity: 0.7
            font.family: Settings.uiFontFamily
            font.pixelSize: 13
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            radius: Settings.r(999)
            color: resetMouse.containsMouse ? Settings.fillHover : Settings.fill
            border.width: 0

            Text {
                anchors.centerIn: parent
                text: "Сбросить расположение"
                color: Colors.text
                font.family: Settings.uiFontFamily
                font.pixelSize: 13
            }
            KeyboardMouseArea {
                id: resetMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Settings.barLeft = "logo,workspaces"
                    Settings.barCenter = "clock"
                    Settings.barRight = "network,bluetooth,sound,notifications"
                }
            }
        }
    }
}
