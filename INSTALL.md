# Установка шаг за шагом

Все команды даны копипастой. Пути можно заменить на свои, но тогда меняйте их везде.

Обозначения:
- **x86-64-машина** — компьютер, где идёт сборка (Windows/Linux/macOS, процессор x86-64).
- **плата** — Orange Pi 4 Pro с PPSSPP.

---

## 1. Скачать генератор (на x86-64)

```bash
mkdir -p ~/nfsu2 && cd ~/nfsu2
curl -LO https://github.com/jussimir-labs/OpenUG2-PSP/releases/download/v0.4.2.1/NFSU2-Generator-linux-x64.zip
curl -LO https://github.com/jussimir-labs/OpenUG2-PSP/releases/download/v0.4.2.1/NFSU2-Generator-linux-x64.zip.sha256

# сверка контрольной суммы (должно совпасть)
sha256sum -c NFSU2-Generator-linux-x64.zip.sha256

unzip -q NFSU2-Generator-linux-x64.zip -d gen
cd gen/NFSU2-Generator-linux-x64
```

Ожидаемое значение для 0.4.2.1:

```
5569eb5b290f8f3687385c640fb2c7afc4d9f4cfbeccaf0027ff7ea781c89d8d
```

Проверка комплекта:

```bash
export NFSU2_BUNDLE_ROOT="$PWD"
./nfsu2-generator doctor
```

Должно ответить `{"ready": true, "problems": [], ...}`. Если ругается на `lame` или
`cjpegli` — значит переменная `NFSU2_BUNDLE_ROOT` не выставлена: встроенные инструменты
ищутся именно по ней.

## 2. Положить образ своего диска

Нужен **US/NTSC-U**: PS2 `SLUS_210.65` либо Xbox US. Проверить, что образ тот:

```bash
7z l "/path/to/SLUS_210.65.Need for Speed Underground 2.iso" | head -20
# метка тома UNDERGROUND2, внутри NFSUNDER/ZDIR.BIN и ZZDATA0..3.BIN
```

Быстрая проверка серийника внутри образа:

```bash
python3 - <<'PY'
import re
d = open("/path/to/game.iso", "rb").read(6_000_000)
print([m.group().decode() for m in re.finditer(rb"SLUS[_. ]?210[._]\d{2}", d)][:3])
PY
```

Должно быть `SLUS_210.65`. Если видно `SLES_...` — это PAL, генератор его отвергнет.

## 3. Собрать игровые данные (на x86-64)

```bash
cd ~/nfsu2/gen/NFSU2-Generator-linux-x64
export NFSU2_BUNDLE_ROOT="$PWD"

# сначала сухая проверка: хэш ISO, наличие инструментов, готовность
./runtime/python/bin/python3 build_game.py \
  "/path/to/SLUS_210.65.Need for Speed Underground 2.iso" \
  --source ps2 --check-only

# полная сборка, включая 28 роликов
./runtime/python/bin/python3 build_game.py \
  "/path/to/SLUS_210.65.Need for Speed Underground 2.iso" \
  --output ~/nfsu2/out --source ps2 --jobs 4 --accept-unknown-iso
```

Параметры:

| Флаг | Зачем |
|---|---|
| `--source ps2` | источник — диск PS2 (для Xbox: `--source xbox`) |
| `--jobs 4` | 4 процесса конвертации; больше не нужно на 4–8 потоках |
| `--accept-unknown-iso` | образ с неизвестным хэшем, но совпавшими файлами (см. ниже) |
| `--skip-movies` | НЕ использовать, если нужны клипы: экономит ~30 минут, но ломает сверку |

Про `--accept-unknown-iso`: у нас хэш ISO не совпал с эталонным, при этом 179 файлов
диска сошлись, а различались только два служебных модуля PS2 —
`B3/IOP/IOPRP280.IMG` и `NETGUI/IOPMODS/IOPRP300.IMG`. Это прошивки IOP, к игровым
данным отношения не имеют, поэтому сборку продолжали с этим флагом. Если у вас
расходятся **игровые** файлы (ZZDATA, `SLUS_210.65`) — образ не тот, флаг использовать
нельзя.

У нас полная сборка заняла **30 мин 54 с** и дала **170 файлов, 1,9 ГБ**, финальная
сверка прошла полностью: 108 файлов идентичны эталону, 62 эквивалентны (различия
округления на нашем процессоре), расхождений нет.

Результат: `~/nfsu2/out/PSP/GAME/NFSU2VIEW` — эту папку целиком и переносим.

### Проверка после сборки

```bash
D=~/nfsu2/out/PSP/GAME/NFSU2VIEW
ls "$D" | wc -l                 # 170 при полной сборке
ls "$D" | grep -c '^movie-'     # 26 роликов (movie-*.n2mv)
ls -la "$D/EBOOT.PBP"           # версия 0.4.2.1, около 5,8 МБ
ls -la "$D/music.mp3"           # ~108 МБ
cat ~/nfsu2/out/relatorio.json | head -c 400
```

Если `music.idx` в папке нет, а музыка нужна — забрать его из рабочей папки:

```bash
find ~/nfsu2/out/.trabalho -name music.idx -exec cp {} "$D/" \;
```

(подробнее — в README, «Грабли»).

## 4. Установить PPSSPP (на плате)

```bash
mkdir -p ~/.local/opt/ppsspp && cd ~/.local/opt/ppsspp
curl -LO https://github.com/hrydgard/ppsspp/releases/download/v1.20.4/PPSSPP-v1.20.4-anylinux-aarch64.AppImage
chmod +x PPSSPP-v1.20.4-anylinux-aarch64.AppImage
mv PPSSPP-v1.20.4-anylinux-aarch64.AppImage PPSSPP.AppImage
./PPSSPP.AppImage --version
```

## 5. Скопировать игру (на плату)

С машины сборки:

```bash
rsync -a ~/nfsu2/out/PSP/GAME/NFSU2VIEW/ <плата>:~/.config/ppsspp/PSP/GAME/NFSU2VIEW/
```

Или прямо на плате, если папка уже там:

```bash
mkdir -p ~/.config/ppsspp/PSP/GAME
du -sh ~/.config/ppsspp/PSP/GAME/NFSU2VIEW     # ожидается ~2,0 ГБ
ls ~/.config/ppsspp/PSP/GAME/NFSU2VIEW | wc -l # 170
```

## 6. Применить настройки PPSSPP

Из этого репозитория:

```bash
./scripts/apply-settings.sh
```

Скрипт делает резервные копии и кладёт игровой конфиг
[`config/EBOO00649_ppsspp.ini`](config/EBOO00649_ppsspp.ini) в
`~/.config/ppsspp/PSP/SYSTEM/`, а в глобальном `ppsspp.ini` проверяет три ключа звука.

**Почему именно так:** в PPSSPP два уровня настроек. Глобальный `ppsspp.ini` действует
на все игры, а `EBOO00649_ppsspp.ini` — только на «NFSU2 PSP v0.4.2.1» и **перекрывает**
глобальный. Игровой файл создаётся, когда в меню паузы выбрать «Настройки игры» и
что-то поменять. Если править только глобальный конфиг, для этой игры правки могут
не примениться.

Эмулятор должен быть закрыт: PPSSPP пишет конфиги при выходе.

Ручной минимум, если скрипт не подходит:

```bash
# игровой конфиг
cp config/EBOO00649_ppsspp.ini ~/.config/ppsspp/PSP/SYSTEM/

# глобальные ключи звука (в ppsspp.ini, секция [Sound])
# AudioBufferSize = 4096
# AudioSyncMode = 0
# ExtraAudioBuffering = False
```

## 7. Запуск

```bash
./scripts/run-nfsu2.sh
```

Или вручную:

```bash
cd ~/.local/opt/ppsspp
DISPLAY=:0 XAUTHORITY="$HOME/.Xauthority" ./PPSSPP.AppImage \
  "$HOME/.config/ppsspp/PSP/GAME/NFSU2VIEW/EBOOT.PBP"
```

Управление с клавиатуры (значения PPSSPP по умолчанию): стрелки — крестовина,
`Z` — Cross, `X` — Circle, `A`/`S` — Square/Triangle, `Enter` — подтверждение,
`Esc` — меню эмулятора. На панели удобнее сенсорные кнопки — они включены.

## 8. Если что-то не так

| Симптом | Причина и лечение |
|---|---|
| Генератор требует `lame`/`cjpegli` | не выставлен `NFSU2_BUNDLE_ROOT` |
| «PAL and other revisions are refused» | образ PAL/SLES — нужен US `SLUS_210.65` |
| «N extracted files differ» | образ другой ревизии; для двух IOP-модулей допустим `--accept-unknown-iso` |
| В игре нет музыки | отсутствует `music.idx` (см. шаг 3) |
| Нет вступительных роликов | сборка шла с `--skip-movies` |
| Звук хрипит/тянется в меню | PPSSPP не держит кадры: см. настройки и [docs/PERFORMANCE.md](docs/PERFORMANCE.md) |
| Не работают стрелки и крест | `controls.ini` с Android-кодами; отложить файл и перезапустить |
| Чёрный экран при старте | проверить, что перенесена папка целиком (170 файлов) |
