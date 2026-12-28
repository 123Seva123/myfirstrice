import QtQuick
import QtQuick.Controls
import "."

// Общая полоса прокрутки: видна, только когда содержимое не помещается
ScrollBar {
    id: bar
    policy: ScrollBar.AsNeeded
    // прячем всю полосу, а не только ползунок: невидимая полоса страницы
    // перекрывала полосу списка под ней и забирала клики
    visible: size < 1.0
    implicitWidth: 10
    // в длинных списках ползунок не превращается в точку
    minimumSize: 0.1
    background: Item {}
    contentItem: Rectangle {
        implicitWidth: 10
        radius: Settings.r(5)
        color: Colors.primary
        opacity: bar.pressed ? 0.9 : bar.active || bar.hovered ? 0.7 : 0.4
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }
}
