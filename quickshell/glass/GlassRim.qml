import QtQuick
import ".."

// Блики матового стекла на меню. Само размытие окон за меню делает Hyprland (правило слоя в conf/rules.lua)
Rectangle {
    anchors.fill: parent
    visible: Settings.glass
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, Settings.lightTheme ? 0.55 : 0.16)
    gradient: Gradient {
        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.10) }
        GradientStop { position: 0.35; color: Qt.rgba(1, 1, 1, 0.02) }
        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.04) }
    }
}
