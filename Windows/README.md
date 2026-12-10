# kranval audio — Windows

Windows-клиент для локальной расшифровки аудио и видео. Интерфейс построен на PySide6, распознавание использует общий Python backend и Whisper.

## Что поддерживается

- Windows x64.
- Whisper Small, Base, Medium, Large-v3 и Large-v3 Turbo.
- Автоматический выбор CUDA при достаточном объёме свободной видеопамяти; иначе — CPU.
- Автоопределение языка, русский и английский.
- MP3, WAV, M4A, MP4, MOV, FLAC, OGG, OPUS, MKV, WEBM и другие форматы FFmpeg.
- Локальная обработка; после загрузки модели подключение к интернету не требуется.
- Текст сохраняется в TXT рядом с исходной записью.

## Какую модель выбрать

По умолчанию выбрана **Whisper Small — рекомендованная модель**. Это сбалансированный вариант для большинства записей. Ей требуется примерно 2 ГБ VRAM.

- **Small** — рекомендуемая: баланс точности, скорости и требований к памяти.
- **Base** — компактнее и быстрее, но уступает по точности.
- **Medium** — точнее, однако требует около 5 ГБ VRAM.
- **Large-v3 Turbo** — рассчитана на видеокарты с большим объёмом памяти.
- **Large-v3** — максимальная точность, но очень высокие требования к памяти.

Оценки VRAM основаны на таблице моделей OpenAI Whisper. Интерфейс дополнительно проверяет доступную видеопамять перед запуском: если выбранная модель не помещается на GPU, она запускается на CPU.

Для GTX 1650 с 4 ГБ VRAM рекомендованная модель — Small.

## CUDA и CPU

Windows runtime использует PyTorch с CUDA 11.8. На CUDA-совместимой NVIDIA GPU приложение автоматически выбирает видеокарту, если свободной VRAM хватает для выбранной модели. Иначе используется CPU, без необходимости менять настройки вручную.

CUDA 11.8 поддерживает совместимость с драйверами NVIDIA для Windows от версии 452.39. На более старых драйверах либо при отсутствии CUDA приложение работает через CPU. Для лучшей совместимости рекомендуется установить актуальный NVIDIA Game Ready или Studio Driver.

## Сборка

Нужны Windows x64, PowerShell 5.1 или новее, интернет для загрузки зависимостей и Microsoft Visual C++ Redistributable x64.

Из корня репозитория запустить:

    Set-ExecutionPolicy -Scope Process Bypass
    .\Windows\build.ps1

Сборка создаёт самодостаточную папку:

    dist\kranval audio\
      kranval audio.exe     # native launcher
      python\               # CPython 3.12 embedded + runtime packages
      Backend\
      Windows\
      Resources\
      ffmpeg.exe
      Start.cmd             # запасной запуск
      Start.ps1
      support\VC_redist.x64.exe
      LICENSE
      README_RU.md

Запускай kranval audio.exe. Если графический launcher не срабатывает, можно использовать Start.cmd.

Папку можно переместить на другой компьютер с Windows x64. Пользователю не требуется отдельно устанавливать Python или запускать команды. На целевом ПК должен быть Microsoft Visual C++ Redistributable x64; при необходимости launcher покажет стандартный запрос UAC и установит официальный runtime из папки support.

## Запуск из исходников

После создания виртуального окружения и установки Windows\requirements.txt:

    python .\Windows\kranval_audio.py

## Архитектура

- kranval_audio.py — Windows UI, процессы FFmpeg и backend.
- launcher.py — небольшой native launcher, который проверяет системный runtime и запускает embedded Python.
- ../Backend/backend.py — общий backend распознавания. Переменные KRANVAL_WHISPER_DEVICE и KRANVAL_GPU_NAME задают вычислительное устройство.
- ../Backend/model_manager.py — проверка кэша и загрузка моделей Whisper.
- FFmpeg — статическая LGPL-сборка, скачивается скриптом сборки и проверяется по checksum-файлу соответствующего релиза.

Qwen3-ASR через MLX доступен только на macOS Apple Silicon и в Windows-интерфейсе пока не предлагается.
