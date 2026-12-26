#!/usr/bin/env bash
# Список приложений без прозрачности и размытия (их читает hypr/conf/rules.lua).
# Использование: set-opaque.sh add|remove КЛАСС_ОКНА
set -eu

action=${1:-}
class=${2:-}
file="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/opaque-apps"

[[ -n $class && $class != *$'\n'* ]] || { echo "Нужен класс окна" >&2; exit 1; }
# Пока файла нет, действует список по умолчанию (такой же в rules.lua и OpaqueTab.qml)
[[ -f $file ]] || printf 'discord\nvesktop\n' > "$file"

# Регистр букв в классе не важен
rest=$(grep -ivxF -- "$class" "$file" || true)
case $action in
    add)    printf '%s\n' "$rest" "$class" | sed '/^$/d' > "$file" ;;
    remove) printf '%s\n' "$rest" | sed '/^$/d' > "$file" ;;
    *)      echo "Использование: $0 add|remove КЛАСС" >&2; exit 1 ;;
esac
hyprctl reload >/dev/null
