# Настройки PPSSPP

Значения ниже — рабочий набор на Orange Pi 4 Pro, подобранный под этот порт.
Ориентир один: **держать 100 % скорости эмуляции**. Как только PPSSPP теряет кадры,
звук в порте начинает тянуться и хрипеть (в меню это слышно сразу, в гонке — только
на старте).

Файл настроек: `~/.config/ppsspp/PSP/SYSTEM/ppsspp.ini`.
**Правки применять при закрытом PPSSPP** — при выходе эмулятор перезаписывает конфиг.

## Графика

| Параметр | Значение | Почему так |
|---|---|---|
| `GraphicsBackend` | `3` (Vulkan) | на PowerVR Vulkan заметно быстрее OpenGL/zink |
| `InternalResolution` | `1` (нативно 480×272) | выше — красивее, но эмулятор перестаёт держать кадры |
| `TextureFiltering` | `1` | простая фильтрация, дешевле для GPU |
| `Smart2DTexFiltering` | `False` | лишняя работа без выигрыша в картинке |
| `AnisotropyLevel` | `0` | на панели 1024×600 не видно, а стоит кадров |
| `HighQualityDepth` | `0` | качество глубины не влияет на картинку PSP |
| `SplineBezierQuality` | `0` | низкое качество сплайнов — быстрее |
| `SoftwareSkinning` | `False` | скиннинг на GPU быстрее |
| `MultiSampleLevel` | `0` (MSAA выкл.) | на PowerVR MSAA даёт вертикальные полосы и «пунктир» |
| `FrameSkip` | `1` | разрешаем пропуск одного кадра |
| `AutoFrameSkip` | `True` | эмулятор сам решает, когда пропустить, чтобы держать скорость |
| `VerticalSync` | `False` | панель работает на 66,45 Гц; синхронизация с ней роняет темп вдвое |
| `FullScreen` | `True` | полный экран на панели |
| `DisplayCropTo16x9` | `True` | 480×272 — 16:9, лишние полосы обрезаются |
| `MultiThreading` | `True` | многопоточная отрисовка |
| `HardwareTransform` | `True` | трансформации на GPU |
| `UberShaderVertex` / `UberShaderFragment` | `True` | меньше переключений шейдеров |
| `SkipBufferEffects` | `False` | мы пробовали `True` ради скорости; на этой сборке оставили выключенным |
| `iShowStatusFlags` | `3` | показывать счётчик FPS: по нему видно, держит ли эмулятор темп |

## Звук

| Параметр | Значение | Почему так |
|---|---|---|
| `Enable` | `True` | звук включён |
| `AudioBufferSize` | `4096` | при 256 (~5 мс) звук гарантированно захлёбывается |
| `AudioSyncMode` | `0` | не подгонять звук под кадры: иначе при просадке FPS он «жуётся» |
| `ExtraAudioBuffering` | `False` | дополнительная буферизация добавляла рассинхрон и эхо |
| `ReverbRelativeVolume` | `0` | у порта свой реверб; эмуляторный поверх него даёт эхо |
| `FillAudioGaps` | `True` | пропуски заполняются тишиной, а не повтором буфера |
| `AutoAudioDevice` | `True` | вывод на устройство по умолчанию |
| `GameVolume` | `100` | полная громкость внутри эмулятора |

В самой игре звук тоже надо включить: в меню порта есть отдельный пункт (у нас он был
выключен по умолчанию, и музыка не играла).

## Управление

- `controls.ini` в `~/.config/ppsspp/PSP/SYSTEM/` должен быть **удалён или отложен**,
  если в нём Android-коды вида `Cross = 1-66`: с ними стрелки и крест могут не доходить
  до игры. PPSSPP сам создаст файл с рабочими значениями.
- Сенсорные кнопки включены (`ShowTouchControls = True`): на панели 1024×600 играть
  ими удобнее, чем с клавиатуры.

## Готовый фрагмент ppsspp.ini

```ini
[Graphics]
iShowStatusFlags = 3
GraphicsBackend = 3 (VULKAN)
SkipBufferEffects = False
HardwareTransform = True
SoftwareSkinning = False
TextureFiltering = 1
Smart2DTexFiltering = False
InternalResolution = 1
HighQualityDepth = 0
FrameSkip = 1
AutoFrameSkip = True
AnisotropyLevel = 0
MultiSampleLevel = 0
FullScreen = True
DisplayCropTo16x9 = True
TexScalingLevel = 1
TexScalingType = 0
TexDeposterize = True
VerticalSync = False
SplineBezierQuality = 0
HardwareTessellation = False
InflightFrames = 3
RenderDuplicateFrames = True
MultiThreading = True
ShaderCache = True
UberShaderVertex = True
UberShaderFragment = True
DisplayRefreshRate = 60

[Sound]
Enable = True
ExtraAudioBuffering = False
AudioBufferSize = 4096
FillAudioGaps = True
AudioSyncMode = 0
GameVolume = 100
ReverbRelativeVolume = 0
AltSpeedRelativeVolume = 100
AutoAudioDevice = True
AudioMixWithOthers = True
```

Применить программно — `scripts/apply-settings.sh` (делает бэкап и правит только
перечисленные ключи).

## Что не стоит включать

| Параметр | Почему |
|---|---|
| MSAA (`MultiSampleLevel` > 0) | артефакты на PowerVR: полосы и «пунктир» по кадру |
| Внутреннее разрешение 3× и выше | красивее, но PPSSPP перестаёт держать 60 кадров, звук рвётся |
| `VerticalSync` | панель 66,45 Гц роняет темп до половины |
| Апскейл текстур xBRZ (`TexScalingLevel` > 1) | тратит память и процессор, выигрыш на 480×272 незаметен |
| `ExtraAudioBuffering` | даёт эхо и рассинхрон |
