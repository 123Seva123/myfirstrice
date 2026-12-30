#!/usr/bin/env bash
# Собирает шейдеры в .qsb (нужен qsb из qt6-shadertools). Готовые .qsb лежат в репозитории,
# так что запускать это нужно только после правки .vert/.frag.
set -euo pipefail
cd "$(dirname "$0")"
# В Arch qsb лежит вне PATH, в /usr/lib/qt6/bin
qsb=${QSB:-$(command -v qsb || command -v qsb6 || ls /usr/lib/qt6/bin/qsb 2>/dev/null || true)}
[ -n "$qsb" ] || { echo "qsb не найден: поставьте qt6-shadertools" >&2; exit 1; }
"$qsb" --qt6 -o glass.vert.qsb glass.vert
"$qsb" --qt6 -o glass.frag.qsb glass.frag
echo "готово: glass.vert.qsb glass.frag.qsb"
