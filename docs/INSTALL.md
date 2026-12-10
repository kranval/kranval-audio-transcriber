# Installing kranval audio / Установка kranval audio

Select the guide for your platform:

- [Windows 10/11 x64 — Setup, model download, CUDA and uninstall](INSTALL_WINDOWS.md)
- [macOS 14+ Apple Silicon — DMG and Gatekeeper](INSTALL.md#english)

## macOS

### Requirements

- Apple Silicon Mac (M1 or newer).
- macOS 14 or newer.
- Internet access for the first download of a speech model.

Python, FFmpeg, Homebrew and other package managers are not required.

### Install the app

1. Download kranval-audio-1.1.0-AppleSilicon.dmg from the repository's Releases page.
2. Open the DMG.
3. Drag kranval audio.app to Applications.
4. Eject the mounted kranval audio disk image.
5. Launch kranval audio from Applications.

The app includes CPython, Whisper, PyTorch, MLX, Qwen3-ASR and FFmpeg 8.1.4. AVFoundation is tried first; the bundled FFmpeg decoder automatically handles formats macOS cannot read. There is no separate runtime installer and no Terminal step.

### Allow the first launch in Gatekeeper

The public preview is ad-hoc signed and has not been notarized by Apple. macOS may show a security warning the first time you open it.

1. Try to open Applications → kranval audio once. If macOS displays a security warning, close it.
2. Open System Settings → Privacy & Security.
3. Scroll to the Security section and click Open Anyway next to the kranval audio launch warning.
4. Confirm Open in the dialog. Enter your Mac password if macOS asks for it.
5. Launch kranval audio again from Applications.

This approval applies to kranval audio; it does not disable Gatekeeper for other apps. Alternatively, Control-click kranval audio.app in Finder, choose Open, and confirm Open.

### Download a speech model

The app runtime is already included. On first launch:

1. Choose Whisper or Qwen3-ASR in the model list.
2. Click Download model.
3. Keep the Mac connected to the internet until the progress indicator completes.

Model weights are downloaded separately and stored in your user cache. They are not included in the DMG because they are large files. After a model is downloaded, transcription runs locally on the Mac.

### Verify the download (optional)

Download SHA256SUMS.txt alongside the DMG, SBOM and FFmpeg source archive. Put all four files in the same folder and run:

    shasum -a 256 -c SHA256SUMS.txt

A successful check prints OK next to each listed file. The FFmpeg source archive is published to comply with its LGPL source-redistribution requirements.

## Русский

### Что потребуется

- Mac на Apple Silicon (M1 или новее).
- macOS 14 или новее.
- Интернет для первой загрузки выбранной модели распознавания.

Python, FFmpeg, Homebrew и другие пакетные менеджеры не требуются.

### Установка приложения

1. Скачай kranval-audio-1.1.0-AppleSilicon.dmg со страницы Releases репозитория.
2. Открой DMG.
3. Перетащи kranval audio.app в папку Программы (Applications).
4. Извлеки подключённый образ kranval audio.
5. Запусти kranval audio из папки Программы.

Внутри приложения уже находятся CPython, все пакеты для Whisper, PyTorch, MLX и Qwen3-ASR, а также FFmpeg 8.1.4. Сначала используется AVFoundation; встроенный FFmpeg автоматически обрабатывает форматы, которые macOS не умеет читать. Отдельного установщика runtime и шага с Terminal нет.

### Первый запуск и Gatekeeper

Публичная preview-сборка имеет ad-hoc-подпись и не прошла нотариализацию Apple. Поэтому macOS может показать предупреждение при первом запуске.

1. Один раз попробуй открыть Программы → kranval audio. Если macOS покажет предупреждение безопасности, закрой его.
2. Открой Системные настройки → Конфиденциальность и безопасность.
3. В разделе Безопасность нажми Всё равно открыть рядом с сообщением о kranval audio.
4. Подтверди запуск кнопкой Открыть. При необходимости введи пароль Mac.
5. Снова запусти kranval audio из папки Программы.

Это разрешение относится только к kranval audio. Отключать Gatekeeper целиком не нужно. Альтернативный способ: в Finder нажми правой кнопкой мыши (или Control-click) по kranval audio.app, выбери Открыть и подтверди запуск.

### Загрузка модели

Runtime приложения уже встроен. При первом запуске:

1. Выбери Whisper или Qwen3-ASR в списке моделей.
2. Нажми Загрузить модель.
3. Не отключай Mac от интернета, пока индикатор загрузки не завершится.

Веса моделей скачиваются отдельно и хранятся в пользовательском кеше. В DMG они не входят, поскольку занимают много места. После загрузки модели распознавание выполняется локально на Mac.

### Проверка файла (необязательно)

Скачай SHA256SUMS.txt вместе с DMG, SBOM и исходным архивом FFmpeg, положи все четыре файла в одну папку. В Терминале выполни:

    shasum -a 256 -c SHA256SUMS.txt

При успешной проверке рядом с каждым файлом появится OK. Исходный архив FFmpeg опубликован вместе с релизом для выполнения требований LGPL.

## Security note / Примечание по безопасности

The initial kranval audio public DMG is ad-hoc signed and has not been notarized by Apple. Only download it from this repository's official Releases page. A later Developer ID-signed and notarized release can remove the first-launch warning.

Первая публичная сборка kranval audio собрана с ad-hoc-подписью и не прошла нотариализацию Apple. Скачивай её только со страницы Releases официального репозитория. В будущем можно выпустить сборку с Developer ID и нотариализацией, чтобы убрать предупреждение при первом запуске.
