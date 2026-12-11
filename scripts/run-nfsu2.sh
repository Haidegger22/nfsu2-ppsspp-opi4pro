#!/usr/bin/env bash
# Запуск Need for Speed: Underground 2 (PSP-порт OpenUG2-PSP) в PPSSPP.
# Скопируйте в ~/.local/bin/nfsu2-psp.sh и сделайте исполняемым.
set -u

PPSSPP_DIR="${PPSSPP_DIR:-$HOME/.local/opt/ppsspp}"
PPSSPP_BIN="${PPSSPP_BIN:-$PPSSPP_DIR/PPSSPP.AppImage}"
GAME_DIR="${GAME_DIR:-$HOME/.config/ppsspp/PSP/GAME/NFSU2VIEW}"
EBOOT="$GAME_DIR/EBOOT.PBP"

export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"

if [ ! -x "$PPSSPP_BIN" ]; then
  echo "Не найден PPSSPP: $PPSSPP_BIN" >&2
  echo "Задайте PPSSPP_BIN или положите AppImage в $PPSSPP_DIR" >&2
  exit 1
fi

if [ ! -f "$EBOOT" ]; then
  echo "Не найден EBOOT: $EBOOT" >&2
  echo "Соберите игру генератором и скопируйте папку NFSU2VIEW (см. INSTALL.md)" >&2
  exit 1
fi

# Держим частоты на максимуме, пока идёт игра (нужен sudo; если недоступно — просто пропускаем).
if command -v cpupower >/dev/null 2>&1; then
  sudo -n cpupower frequency-set -g performance >/dev/null 2>&1 || true
fi

cd "$PPSSPP_DIR" || exit 1
exec "$PPSSPP_BIN" "$EBOOT" >> "${LOG:-/tmp/nfsu2-psp.log}" 2>&1
