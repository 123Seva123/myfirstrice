#!/usr/bin/env bash
# Сохраняет и применяет прозрачность и размытие.
# Использование: set-opacity.sh kitty|active|inactive ПРОЦЕНТ (100 — непрозрачно)
#                set-opacity.sh blur-size 0..20 (0 — размытие выключено)
#                set-opacity.sh blur-passes 1..5
set -eu

role=${1:-}
value=${2:-}
[[ $value =~ ^[0-9]{1,3}$ ]] || { echo "Нужно число: $value" >&2; exit 1; }
value=$((10#$value))
case $role in
    blur-size)   min=0  max=20 ;;
    blur-passes) min=1  max=5 ;;
    *)           min=30 max=100 ;;
esac
(( value < min )) && value=$min
(( value > max )) && value=$max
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
    blur-size|blur-passes)
        echo "$value" > "$config/hypr/$role"
        hyprctl reload >/dev/null
        ;;
    *) echo "Неизвестно, что менять: $role" >&2; exit 1 ;;
esac
