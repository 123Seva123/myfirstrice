#!/bin/bash
# Запускает команду в терминале по умолчанию (тот, что выбран во вкладке Defaults).
# Нужен лаунчеру для приложений с Terminal=true (htop, nvim и т.п.).
floating_updates=0
if [ "${1:-}" = --updates ]; then
    floating_updates=1
    shift
fi
[ $# -eq 0 ] && exit 1

term=$("$(dirname "$0")/get-default.sh" terminal)
[ -z "$term" ] && term=kitty

if [ "$floating_updates" = 1 ]; then
    case $term in
        kitty)     exec kitty --class rice-updates --title "Обновление пакетов" -e "$@" ;;
        alacritty) exec alacritty --class rice-updates --title "Обновление пакетов" -e "$@" ;;
        foot)      exec foot --app-id=rice-updates --title="Обновление пакетов" -- "$@" ;;
        wezterm)   exec wezterm start --always-new-process --class rice-updates -- "$@" ;;
    esac
fi

case $term in
    wezterm) exec wezterm start -- "$@" ;;
    *)       exec "$term" -e "$@" ;;
esac
