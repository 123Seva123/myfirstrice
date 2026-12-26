import QtQuick
import QtQuick.Layouts
import ".."

// Прозрачность терминала и окон и размытие под прозрачным.
ColumnLayout {
    spacing: 16

    OpacityRow {
        Layout.fillWidth: true
        title: "Фон терминала"
        role: "kitty"
        path: "kitty/opacity.conf"
        fallback: 80
    }
    OpacityRow {
        Layout.fillWidth: true
        title: "Активное окно"
        role: "active"
        path: "hypr/opacity-active"
    }
    OpacityRow {
        Layout.fillWidth: true
        title: "Неактивные окна"
        role: "inactive"
        path: "hypr/opacity-inactive"
    }

    OpacityRow {
        Layout.fillWidth: true
        title: "Сила размытия (0 — выкл.)"
        role: "blur-size"
        path: "hypr/blur-size"
        from: 0
        to: 20
        step: 1
        fallback: 3
        unit: ""
        scale100: 1
    }
    OpacityRow {
        Layout.fillWidth: true
        title: "Проходы размытия (мягче, но тяжелее)"
        role: "blur-passes"
        path: "hypr/blur-passes"
        from: 1
        to: 5
        step: 1
        fallback: 1
        unit: ""
        scale100: 1
    }

    Item { Layout.fillHeight: true }
}
