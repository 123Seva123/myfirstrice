import QtQuick
import ".."

// Блики матового стекла на меню. Само размытие окон за меню делает Hyprland (правило слоя в conf/rules.lua)
Rectangle {
    anchors.fill: parent
    visible: Settings.glass
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, Settings.lightTheme ? 0.48 : 0.28)
    gradient: Gradient {
        GradientStop { position: 0.0; color: Qt.rgba(0.92, 0.97, 1, 0.16) }
        GradientStop { position: 0.25; color: Qt.rgba(1, 1, 1, 0.025) }
        GradientStop { position: 0.55; color: Qt.rgba(1, 1, 1, 0.0) }
        GradientStop { position: 1.0; color: Qt.rgba(1, 0.96, 0.90, 0.065) }
    }
}
