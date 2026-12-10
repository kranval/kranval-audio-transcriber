# kranval audio — Windows

Windows-клиент для локальной расшифровки аудио и видео. Приложение не отправляет исходные записи на облачный сервис. Интерфейс построен на PySide6, распознавание использует общий Python backend и Whisper.

## Установка

Доступны две версии. Выбирай только одну: CPU или NVIDIA.

| Версия | Загрузка | Установленный размер | Когда выбирать |
|---|---:|---:|---|
| **CPU** | около 279 МиБ | около 0,89 ГБ | Нет NVIDIA GPU или достаточно распознавания на процессоре |
| **NVIDIA CUDA** | около 2,47 ГБ | около 4,73 ГБ | Есть совместимая NVIDIA GPU и требуется ускорение CUDA |

Открой [релиз Windows 1.2.0 preview](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview).

### CPU-версия

Скачай оба файла Setup и контрольные суммы:

- **kranval-audio-1.2.0-windows-x64-cpu-setup.exe**
- **kranval-audio-1.2.0-windows-x64-cpu-setup-1.bin**
- **SHA256SUMS.txt**

Эта версия содержит CPU-сборку PyTorch, Whisper, PySide6 и LGPL FFmpeg. CUDA и NVIDIA-драйвер не требуются. Распознавание выполняется на CPU.

### NVIDIA CUDA-версия

Скачай все четыре файла:

- **kranval-audio-1.2.0-windows-x64-setup.exe**
- **kranval-audio-1.2.0-windows-x64-setup-1.bin**
- **kranval-audio-1.2.0-windows-x64-setup-2.bin**
- **SHA256SUMS.txt**

Эта версия содержит PyTorch 2.6.0 с CUDA 11.8 и предназначена для совместимых видеокарт NVIDIA.

### Установка и проверка файлов

Положи Setup EXE и все соответствующие ему файлы .bin в одну папку. Не смешивай файлы CPU и NVIDIA-версий, не переименовывай их и не перемещай до конца установки.

Перед запуском можно проверить SHA-256 в PowerShell. Выполняй команды для файлов выбранной версии, используя точные имена из комплекта:

~~~powershell
Get-FileHash .\kranval-audio-1.2.0-windows-x64-cpu-setup.exe -Algorithm SHA256
Get-FileHash .\kranval-audio-1.2.0-windows-x64-cpu-setup-1.bin -Algorithm SHA256
~~~

Для NVIDIA-версии проверь её Setup EXE и оба BIN-тома. Сверь значения с соответствующими строками в SHA256SUMS.txt.

Запусти Setup EXE. Установка выполняется в профиль текущего пользователя:

%LOCALAPPDATA%\Programs\kranval audio

Инсталлятор создаёт ярлык в меню «Пуск», по желанию — на рабочем столе, а также запись для удаления в «Параметры → Приложения». Отдельно устанавливать Python, FFmpeg или PyTorch не нужно.

На первом запуске launcher проверяет Microsoft Visual C++ Redistributable x64. Если версия отсутствует или устарела, будет стандартный запрос UAC для установки официального runtime из папки приложения.

Setup пока не подписан сертификатом издателя kranval. SmartScreen может показать предупреждение о неизвестном издателе. Проверяй SHA-256 и не отключай Microsoft Defender.

## Рекомендуемая модель

По умолчанию выбрана **Whisper Small**. Это сбалансированный вариант для большинства записей.

| Модель | Примерная VRAM | Когда выбирать |
|---|---:|---|
| **Small** | 2,5 ГБ | Рекомендуется по умолчанию: баланс скорости и точности |
| Base | 1,4 ГБ | Если нужна более лёгкая и быстрая модель; точность ниже |
| Medium | 5,5 ГБ | Когда важнее точность и есть больше видеопамяти |
| Large-v3 Turbo | 6,5 ГБ | Для более мощных видеокарт |
| Large-v3 | 10,5 ГБ | Максимальная точность; очень высокая потребность в памяти |

Веса модели скачиваются отдельно из приложения после первого запуска. Для Whisper Small потребуется примерно 460 МБ на диске. Оценки VRAM ориентировочные, реальное потребление зависит от длины и параметров аудио и других процессов на GPU.

## NVIDIA CUDA и CPU

NVIDIA-версия использует PyTorch 2.6.0 с CUDA 11.8. При наличии совместимого NVIDIA-драйвера приложение проверяет свободную видеопамять и автоматически выбирает GPU, если выбранная модель помещается. В противном случае используется CPU. Если во время распознавания CUDA сообщает об Out of Memory, backend очищает кеш и повторяет задачу на CPU.

На GTX 1650 с 4 ГБ VRAM рекомендуется NVIDIA-версия и Whisper Small. Base подойдёт, когда важнее скорость и меньшая нагрузка. Для Medium, Turbo и Large-v3 видеопамяти GTX 1650 обычно недостаточно, поэтому они будут работать на CPU.

CPU-версия использует PyTorch 2.6.0+cpu. Она не включает CUDA-библиотеки и не может выполнять вычисления на NVIDIA GPU.

CUDA 11.8 совместима с Windows-драйверами NVIDIA начиная с 452.39. Более новые драйверы Game Ready или Studio предпочтительны.

## Требования

- Windows 10 или Windows 11 x64.
- Для CPU-версии — свободное место для установки (около 0,89 ГБ), модели Whisper Small (около 460 МБ) и временных файлов.
- Для NVIDIA-версии — около 4,73 ГБ для установленной программы, модель распознавания и свободное место для временных файлов.
- Интернет для первой загрузки выбранной модели.
- Microsoft Visual C++ Redistributable x64 (установщик находится в комплекте).
- Для CUDA-ускорения — NVIDIA GPU с совместимым драйвером. Без NVIDIA GPU используй CPU-версию.

Поддерживаются MP3, WAV, M4A, MP4, MOV, FLAC, OGG, OPUS, MKV, WEBM и другие форматы, которые умеет читать FFmpeg. Результат сохраняется в TXT рядом с исходной записью.

## Удаление

Открой **Параметры Windows → Приложения → Установленные приложения**, найди **kranval audio** и выбери «Удалить». Удаление приложения не удаляет скачанные модели из пользовательского кеша Whisper.

## Сборка из исходников

Нужны Windows x64, Python 3.12 x64, Microsoft Visual C++ Redistributable x64 и [Inno Setup 7](https://jrsoftware.org/inno-setup/downloads).

В PowerShell из корня репозитория:

~~~powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Windows\build.ps1
~~~

По умолчанию собирается NVIDIA CUDA-версия. Для CPU-версии:

~~~powershell
.\Windows\build.ps1 -CpuOnly
~~~

Сборщик:
1. Создаёт отдельное виртуальное окружение и устанавливает зафиксированные зависимости.
2. Загружает embedded CPython 3.12 и устанавливает PyTorch соответствующей редакции, Whisper и PySide6.
3. Удаляет статические C++ linker-библиотеки, заголовки разработки, каталоги тестов/benchmark и Python bytecode-кеши, которые не нужны для запуска.
4. Загружает статическую LGPL-сборку FFmpeg и проверяет SHA-256.
5. Создаёт переносимую папку и ZIP, затем компилирует Inno Setup с разделением данных на тома меньше 2 ГиБ.

Для сборки без инсталлятора добавь -SkipInstaller.

## Архитектура

- Windows/kranval_audio.py — Windows UI, запуск FFmpeg и backend.
- Windows/launcher.py — небольшой EXE launcher.
- Windows/installer.iss — NVIDIA Setup; Windows/installer-cpu.iss — CPU Setup.
- Windows/requirements.txt — NVIDIA/CUDA-зависимости; Windows/requirements-cpu.txt — CPU-зависимости.
- ../Backend/backend.py — общий backend распознавания; KRANVAL_WHISPER_DEVICE задаёт CPU или CUDA.
- ../Backend/model_manager.py — кеш и загрузка моделей Whisper.
- FFmpeg — статическая LGPL-сборка.

Qwen3-ASR через MLX доступен только на macOS Apple Silicon и в Windows preview не включён.
