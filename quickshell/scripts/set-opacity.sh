#!/usr/bin/env bash
# Сохраняет и применяет прозрачность.
# Использование: set-opacity.sh kitty|active|inactive ПРОЦЕНТ (100 — непрозрачно)
set -eu

role=${1:-}
value=${2:-}
[[ $value =~ ^[0-9]{1,3}$ ]] || { echo "Нужно число процентов: $value" >&2; exit 1; }
value=$((10#$value))
(( value < 30 )) && value=30
(( value > 100 )) && value=100
frac=$(printf '%d.%02d' $((value / 100)) $((value % 100)))
config="${XDG_CONFIG_HOME:-$HOME/.config}"

case $role in
    kitty)
        echo "background_opacity $frac" > "$config/kitty/opacity.conf"
        # SIGUSR1 заставляет открытые kitty перечитать конфиг
        pkill -USR1 -x kitty 2>/dev/null || true
        ;;
    active|inactive)
        echo "$frac" > "$config/hypr/opacity-$role"
        hyprctl reload >/dev/null
        ;;
    *) echo "Неизвестно, чему менять прозрачность: $role" >&2; exit 1 ;;
esac
