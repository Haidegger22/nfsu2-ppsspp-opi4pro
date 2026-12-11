#!/usr/bin/env bash
# Применяет настройки PPSSPP из этого репозитория к ppsspp.ini.
# Работает при закрытом PPSSPP (эмулятор перезаписывает конфиг при выходе).
set -eu

INI="${INI:-$HOME/.config/ppsspp/PSP/SYSTEM/ppsspp.ini}"

if [ ! -f "$INI" ]; then
  echo "Не найден $INI — запустите PPSSPP хотя бы один раз." >&2
  exit 1
fi

if [ "$INI" = "$HOME/.config/ppsspp/PSP/SYSTEM/ppsspp.ini" ] && pgrep -f "[P]PSSPPSDL" >/dev/null 2>&1; then
  echo "PPSSPP запущен: закройте его, иначе настройки будут перезаписаны." >&2
  exit 1
fi

BACKUP="${INI}.bak-$(date +%Y%m%d-%H%M%S)"
cp -a "$INI" "$BACKUP"
echo "Резервная копия: $BACKUP"

python3 - "$INI" <<'PY'
import re
import sys
from pathlib import Path

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8", errors="surrogateescape")

settings = {
    "iShowStatusFlags": "3",
    "GraphicsBackend": "3 (VULKAN)",
    "SkipBufferEffects": "False",
    "HardwareTransform": "True",
    "SoftwareSkinning": "False",
    "TextureFiltering": "1",
    "Smart2DTexFiltering": "False",
    "InternalResolution": "1",
    "HighQualityDepth": "0",
    "FrameSkip": "1",
    "AutoFrameSkip": "True",
    "AnisotropyLevel": "0",
    "MultiSampleLevel": "0",
    "FullScreen": "True",
    "FullScreenMulti": "False",
    "DisplayCropTo16x9": "True",
    "TexScalingLevel": "1",
    "TexScalingType": "0",
    "TexDeposterize": "True",
    "VerticalSync": "False",
    "SplineBezierQuality": "0",
    "HardwareTessellation": "False",
    "MultiThreading": "True",
    "UberShaderVertex": "True",
    "UberShaderFragment": "True",
    "Enable": "True",
    "ExtraAudioBuffering": "False",
    "AudioBufferSize": "4096",
    "FillAudioGaps": "True",
    "AudioSyncMode": "0",
    "GameVolume": "100",
    "ReverbRelativeVolume": "0",
    "AutoAudioDevice": "True",
    "AudioMixWithOthers": "True",
    "ShowTouchControls": "True",
}

changed, added = [], []
lines = text.splitlines()
seen = set()

for i, line in enumerate(lines):
    m = re.match(r"^(\s*)([A-Za-z0-9_.]+)\s*=\s*(.*)$", line)
    if not m:
        continue
    key = m.group(2)
    if key in settings:
        seen.add(key)
        new = f"{m.group(1)}{key} = {settings[key]}"
        if line != new:
            lines[i] = new
            changed.append(key)

missing = [k for k in settings if k not in seen]
if missing:
    # ключи, которых нет в файле, добавляем в конец соответствующей секции
    out = []
    for line in lines:
        out.append(line)
    text_new = "\n".join(out) + "\n"
    for key in missing:
        # определяем секцию по смыслу
        section = "[Sound]" if key in {
            "Enable", "ExtraAudioBuffering", "AudioBufferSize", "FillAudioGaps",
            "AudioSyncMode", "GameVolume", "ReverbRelativeVolume", "AutoAudioDevice",
            "AudioMixWithOthers",
        } else "[Control]" if key == "ShowTouchControls" else "[Graphics]"
        block = re.search(re.escape(section) + r"\n(.*?)(?=\n\[|\Z)", text_new, re.S)
        if not block:
            text_new += f"\n{section}\n{key} = {settings[key]}\n"
        else:
            insert_at = block.end()
            text_new = text_new[:insert_at].rstrip("\n") + f"\n{key} = {settings[key]}\n" + text_new[insert_at:]
        added.append(key)
    path.write_text(text_new, encoding="utf-8", errors="surrogateescape")
else:
    path.write_text("\n".join(lines) + ("\n" if text.endswith("\n") else ""),
                    encoding="utf-8", errors="surrogateescape")

print("изменено:", ", ".join(changed) if changed else "нет")
print("добавлено:", ", ".join(added) if added else "нет")
PY

if [ -f "$HOME/.config/ppsspp/PSP/SYSTEM/controls.ini" ] && \
   grep -q "1-66" "$HOME/.config/ppsspp/PSP/SYSTEM/controls.ini" 2>/dev/null; then
  echo "ВНИМАНИЕ: controls.ini содержит Android-коды (1-66 и т.п.) —"
  echo "они ломают управление. Файл не тронут; при проблемах переименуйте его:"
  echo "  mv ~/.config/ppsspp/PSP/SYSTEM/controls.ini{,.bak-androidkeys}"
fi

echo "Готово. Запуск: scripts/run-nfsu2.sh"
