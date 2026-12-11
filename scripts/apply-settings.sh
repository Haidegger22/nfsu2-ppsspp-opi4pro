#!/usr/bin/env bash
# Ставит настройки PPSSPP из этого репозитория:
#   1) игровой конфиг EBOO00649_ppsspp.ini (он перекрывает глобальный),
#   2) три ключа звука в глобальном ppsspp.ini.
# PPSSPP должен быть закрыт: при выходе он перезаписывает конфиги.
set -eu

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SYSTEM_DIR="${SYSTEM_DIR:-$HOME/.config/ppsspp/PSP/SYSTEM}"
GAME_INI_SRC="$REPO_DIR/config/EBOO00649_ppsspp.ini"
GLOBAL_INI="${INI:-$SYSTEM_DIR/ppsspp.ini}"
GAME_INI="$SYSTEM_DIR/EBOO00649_ppsspp.ini"
STAMP="$(date +%Y%m%d-%H%M%S)"

if pgrep -f "[P]PSSPPSDL" >/dev/null 2>&1; then
  echo "PPSSPP запущен: закройте его, иначе настройки будут перезаписаны." >&2
  exit 1
fi

if [ ! -f "$GLOBAL_INI" ]; then
  echo "Не найден $GLOBAL_INI — запустите PPSSPP хотя бы один раз." >&2
  exit 1
fi

if [ ! -f "$GAME_INI_SRC" ]; then
  echo "Не найден $GAME_INI_SRC — репозиторий неполный." >&2
  exit 1
fi

# 1. Игровой конфиг: он имеет приоритет над глобальным.
if [ -f "$GAME_INI" ]; then
  cp -a "$GAME_INI" "$GAME_INI.bak-$STAMP"
  echo "Резервная копия: $GAME_INI.bak-$STAMP"
fi
cp -a "$GAME_INI_SRC" "$GAME_INI"
echo "Установлен игровой конфиг: $GAME_INI"

# 2. Глобальный конфиг: только ключи звука, которых нет в игровом.
cp -a "$GLOBAL_INI" "$GLOBAL_INI.bak-$STAMP"
echo "Резервная копия: $GLOBAL_INI.bak-$STAMP"

python3 - "$GLOBAL_INI" <<'PY'
import re
import sys
from pathlib import Path

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8", errors="surrogateescape")

wanted = {
    "AudioBufferSize": "4096",
    "AudioSyncMode": "0",
    "ExtraAudioBuffering": "False",
    "AutoAudioDevice": "True",
}

lines = text.splitlines()
seen, changed = set(), []

for i, line in enumerate(lines):
    m = re.match(r"^(\s*)([A-Za-z0-9_.]+)\s*=\s*(.*)$", line)
    if not m or m.group(2) not in wanted:
        continue
    key = m.group(2)
    seen.add(key)
    new = f"{m.group(1)}{key} = {wanted[key]}"
    if line != new:
        lines[i] = new
        changed.append(key)

missing = [k for k in wanted if k not in seen]
out = "\n".join(lines) + "\n"
if missing:
    block = re.search(r"\[Sound\]\n(.*?)(?=\n\[|\Z)", out, re.S)
    add = "".join(f"{k} = {wanted[k]}\n" for k in missing)
    out = (out[:block.end()].rstrip("\n") + "\n" + add + out[block.end():]) if block else out + "\n[Sound]\n" + add

path.write_text(out, encoding="utf-8", errors="surrogateescape")
print("глобально изменено:", ", ".join(changed) if changed else "нет")
print("глобально добавлено:", ", ".join(missing) if missing else "нет")
PY

if [ -f "$SYSTEM_DIR/controls.ini" ] && grep -q "1-66" "$SYSTEM_DIR/controls.ini" 2>/dev/null; then
  echo
  echo "ВНИМАНИЕ: controls.ini содержит Android-коды (1-66 и т.п.) —"
  echo "с ними клавиатура может не доходить до игры. Файл не тронут; если"
  echo "управление не работает, переименуйте его:"
  echo "  mv $SYSTEM_DIR/controls.ini{,.bak-androidkeys}"
fi

echo
echo "Готово. Запуск: scripts/run-nfsu2.sh"
