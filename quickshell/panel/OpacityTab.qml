import QtQuick
import QtQuick.Layouts
import ".."

// Прозрачность терминала и окон. Размытие под прозрачным задаёт hypr/conf/look.lua (decoration.blur).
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

    Item { Layout.fillHeight: true }
}
