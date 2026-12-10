# Windows installation / Установка Windows

This guide applies to **kranval audio 1.3.0 for Windows x64**.

## English

### Main installer

Download one file from [GitHub Releases](https://github.com/kranval/kranval-audio-transcriber/releases):

- `kranval-audio-1.3.0-windows-x64-setup.exe`

The main installer contains the app, embedded CPython, the CPU inference engine (Faster-Whisper/CTranslate2), and media decoding libraries (PyAV). It does not contain PyTorch, CUDA, cuDNN, FFmpeg.exe, or speech-model weights.

The measured 1.3.0 preview Setup is **132.76 MiB**; a fresh installation uses about **530 MiB**. Model weights are downloaded separately (the Base model used for testing was about **141 MiB**).

Install per-user in the default folder or choose another location. A Start menu shortcut and uninstaller entry are created. On first launch the app checks for Microsoft Visual C++ Redistributable x64 and prompts for the official Microsoft runtime only when needed.

### Download a speech model

Select Base, Small, Medium, Large-v3 Turbo, or Large-v3 in the app and click **Download**. Model files are stored in the user's Hugging Face cache. They are separate from the installer and are reused on subsequent launches.

### Optional NVIDIA acceleration

The application starts in CPU mode. When an NVIDIA GPU is detected, click **Connect NVIDIA**. The app checks whether compatible CUDA 12 / cuDNN 8 libraries are already available. If they are, it uses them without downloading another copy.

Otherwise, the app downloads a separate CUDA runtime archive (about 447 MiB) and installs it under the app's runtime folder. The main installer remains unchanged.

For this CTranslate2 4.4.x build, the NVIDIA Windows driver must be **528.33 or newer**. Update the Game Ready or Studio driver first when the app reports an older version. The CUDA Toolkit does not need to be installed system-wide. If GPU initialization fails, recognition falls back to CPU.

### Verify and uninstall

Compare the Setup SHA-256 with the value published in `SHA256SUMS.txt`. The current preview is not signed with a kranval code-signing certificate, so SmartScreen may show an unknown-publisher warning. Do not disable Defender or Windows security globally.

Uninstall through **Windows Settings → Apps → Installed apps → kranval audio**. Downloaded models are kept in the user's model cache.

## Русский

### Основной установщик

Скачай один файл со страницы [GitHub Releases](https://github.com/kranval/kranval-audio-transcriber/releases):

- `kranval-audio-1.3.0-windows-x64-setup.exe`

В основной установщик входят программа, встроенный CPython, CPU-движок Faster-Whisper/CTranslate2 и библиотеки чтения медиа PyAV. В нём нет PyTorch, CUDA, cuDNN, отдельного ffmpeg.exe и весов моделей.

Измеренный размер preview-установщика 1.3.0 — **132,76 МиБ**, после чистой установки программа занимает около **530 МиБ**. Веса моделей скачиваются отдельно (проверенная модель Base — около **141 МиБ**).

Установка выполняется для текущего пользователя. Можно оставить предложенную папку или выбрать другую. Создаются ярлык в меню «Пуск» и запись для удаления. При первом запуске приложение проверяет Microsoft Visual C++ Redistributable x64 и предлагает установить официальный компонент Microsoft, только если он действительно нужен.

### Загрузка модели

Выбери в программе Base, Small, Medium, Large-v3 Turbo или Large-v3 и нажми **«Загрузить»**. Файлы модели сохраняются в пользовательском кеше Hugging Face. Они не входят в установщик и повторно используются при следующих запусках.

### Дополнительное ускорение NVIDIA

По умолчанию приложение работает на CPU. При обнаружении видеокарты NVIDIA нажми **«Подключить NVIDIA»**. Программа проверит, доступны ли совместимые библиотеки CUDA 12 / cuDNN 8 в системе. Если они уже есть, повторно скачивать их не нужно.

Если библиотек нет, приложение скачает отдельный архив CUDA runtime (около 447 МиБ) и установит его в папку приложения. Основной установщик при этом не меняется.

Для этой сборки CTranslate2 4.4.x нужен драйвер NVIDIA **528.33 или новее**. Если версия ниже, сначала обнови Game Ready или Studio Driver. Полный CUDA Toolkit устанавливать в систему не требуется. При ошибке инициализации GPU распознавание переключается на CPU.

### Проверка и удаление

Сверь SHA-256 Setup со значением из `SHA256SUMS.txt`. Текущая preview-сборка не подписана сертификатом издателя kranval, поэтому SmartScreen может показать предупреждение о неизвестном издателе. Не отключай Microsoft Defender или защиту Windows целиком.

Удалить программу можно через **Параметры Windows → Приложения → Установленные приложения → kranval audio**. Скачанные модели останутся в кеше пользователя.
