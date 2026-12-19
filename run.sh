#!/usr/bin/env bash
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
if [ -n "${GODOT:-}" ] && [ -x "$GODOT" ]; then
  BIN="$GODOT"
elif command -v godot4 >/dev/null 2>&1; then
  BIN="godot4"
elif command -v godot >/dev/null 2>&1; then
  BIN="godot"
elif [ -x "$HOME/Рабочий стол/Godot_v4.8-stable_linux.x86_64" ]; then
  BIN="$HOME/Рабочий стол/Godot_v4.8-stable_linux.x86_64"
else
  echo "Не найден Godot 4.x. Установите Godot 4.8 или задайте переменную окружения GODOT." >&2
  exit 1
fi
exec "$BIN" --path "$DIR" "$@"
