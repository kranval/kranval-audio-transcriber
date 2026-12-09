# Installing kranval / Установка kranval

> **First public build: unsigned and not notarized.** macOS Gatekeeper will show a security warning. You do not need to turn Gatekeeper off globally. Approve kranval once using the steps below.
>
> **Первая публичная сборка не подписана Developer ID и не нотариализована.** macOS покажет предупреждение Gatekeeper. Отключать Gatekeeper целиком не нужно — достаточно один раз разрешить запуск kranval по инструкции ниже.

## English

### Requirements

- Apple Silicon Mac (M1 or newer), macOS 14 or newer.
- Internet access for dependencies and the selected speech model.
- Homebrew. Install it from [brew.sh](https://brew.sh/) if it is not already present.

### Install the app

1. Download `kranval-1.0.0-AppleSilicon.dmg` from the repository's **Releases** page.
2. Open the DMG and drag `kranval.app` to **Applications**.
3. Eject the mounted kranval disk image.

### Allow the first launch in Gatekeeper

1. Open **Applications → kranval** once. macOS may say that Apple cannot verify the developer or check the app for malicious software. Close that warning.
2. Open **System Settings → Privacy & Security**.
3. Scroll to the **Security** section and click **Open Anyway** next to the kranval launch warning.
4. Confirm **Open** in the dialog. Enter your Mac password if macOS asks for it.
5. Launch kranval again from **Applications**.

This approval applies to kranval; it does not require disabling Gatekeeper for other apps. Alternatively, Control-click `kranval.app` in Finder, choose **Open**, and confirm **Open**.

### Install runtime dependencies

1. Make sure Homebrew is installed. The app installer does not install Homebrew itself.
2. In the mounted DMG, Control-click **Install dependencies.command**, choose **Open**, and confirm if macOS asks.
3. Terminal installs Homebrew Python 3.12 (if missing), FFmpeg and the pinned Python dependencies. It creates an isolated environment in `~/Library/Application Support/kranval/venv`.
4. Keep the Mac connected to the internet until the script reports completion. Press Enter to close Terminal.
5. Open kranval from **Applications**.

If Homebrew was missing, install it from [brew.sh](https://brew.sh/) and run **Install dependencies.command** again.

### Download a speech model

Choose Whisper or Qwen3-ASR in kranval and use the model download control. Model weights are downloaded separately and stored in your user cache; they are not included in the DMG. Transcription runs locally after the selected model has downloaded.

### Verify the download (optional)

Download `SHA256SUMS.txt` alongside the DMG. Put both files in the same folder and run:

```bash
shasum -a 256 -c SHA256SUMS.txt
```

A successful check prints `OK` next to each listed file.

## Русский

### Что потребуется

- Mac на Apple Silicon (M1 или новее), macOS 14 или новее.
- Интернет для установки зависимостей и первой загрузки модели.
- Homebrew. Если он не установлен, установи его с [brew.sh](https://brew.sh/).

### Установка приложения

1. Скачай `kranval-1.0.0-AppleSilicon.dmg` со страницы **Releases** репозитория.
2. Открой DMG и перетащи `kranval.app` в папку **Программы (Applications)**.
3. Извлеки подключённый образ kranval.

### Первый запуск и Gatekeeper

1. Один раз попробуй открыть **Программы → kranval**. macOS может сообщить, что не удалось проверить разработчика или приложение на наличие вредоносного ПО. Закрой предупреждение.
2. Открой **Системные настройки → Конфиденциальность и безопасность**.
3. Прокрути до раздела **Безопасность** и нажми **Всё равно открыть** рядом с сообщением о kranval.
4. Подтверди действие кнопкой **Открыть**. При необходимости введи пароль Mac.
5. Снова запусти kranval из папки **Программы**.

Это разрешение относится к kranval и не отключает Gatekeeper для остальных приложений. Альтернативный способ: в Finder нажми правой кнопкой мыши (или Control-click) по `kranval.app`, выбери **Открыть** и подтверди запуск.

### Установка системных зависимостей

1. Убедись, что Homebrew установлен. Скрипт приложения не устанавливает сам Homebrew.
2. В открытом DMG нажми правой кнопкой мыши (или Control-click) по **Install dependencies.command**, выбери **Открыть** и подтверди действие, если macOS спросит.
3. Откроется Терминал. Скрипт установит Homebrew Python 3.12 (если его ещё нет), FFmpeg и закреплённые Python-зависимости. Отдельное окружение создаётся в `~/Library/Application Support/kranval/venv`.
4. Не отключай Mac от интернета, пока скрипт не сообщит об успешном завершении. Нажми Enter, чтобы закрыть Терминал.
5. Запусти kranval из папки **Программы**.

Если Homebrew ещё не был установлен, установи его с [brew.sh](https://brew.sh/) и повторно запусти **Install dependencies.command**.

### Загрузка модели

Выбери Whisper или Qwen3-ASR в приложении и нажми кнопку загрузки модели. Файлы моделей скачиваются отдельно, в DMG они не входят. После загрузки распознавание выполняется локально на Mac.

### Проверка файла (необязательно)

Скачай `SHA256SUMS.txt` вместе с DMG и положи оба файла в одну папку. В Терминале выполни:

```bash
shasum -a 256 -c SHA256SUMS.txt
```

При успешной проверке рядом с каждым файлом появится `OK`.

## Security note / Примечание по безопасности

The initial public DMG is ad-hoc signed and has not been notarized by Apple. Only download it from this repository's official Releases page. Review the source code and checksum before installing if you need additional assurance. A later Developer ID-signed and notarized release can remove the first-launch warning; it is not required to publish or download the source code.

Первая публичная DMG собрана с ad-hoc-подписью и не прошла нотариализацию Apple. Скачивай её только со страницы Releases официального репозитория. При необходимости до установки проверь исходный код и контрольную сумму. В будущем можно выпустить сборку с Developer ID и нотариализацией; для публикации исходников это не требуется.
