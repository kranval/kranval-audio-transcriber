# Windows installation / Установка Windows

This guide applies to the **kranval audio 1.2.0 Windows x64 preview**.

## English

### Download all installer files

Open the [Windows preview release](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview) and download:

- \`kranval-audio-1.2.0-windows-x64-setup.exe\`
- \`kranval-audio-1.2.0-windows-x64-setup-1.bin\`
- \`kranval-audio-1.2.0-windows-x64-setup-2.bin\`
- \`SHA256SUMS.txt\`

The Setup EXE and both BIN volumes are required. Keep them together in the same directory. The installer will ask for the next volume automatically if needed. Do not rename the files.

### Verify downloads

Use PowerShell:

~~~powershell
Get-FileHash .\kranval-audio-1.2.0-windows-x64-setup.exe -Algorithm SHA256
Get-FileHash .\kranval-audio-1.2.0-windows-x64-setup-1.bin -Algorithm SHA256
Get-FileHash .\kranval-audio-1.2.0-windows-x64-setup-2.bin -Algorithm SHA256
~~~

Compare each value with the matching line in \`SHA256SUMS.txt\`.

### Run Setup

1. Keep all three installer files in one folder.
2. Double-click \`kranval-audio-1.2.0-windows-x64-setup.exe\`.
3. Choose the install location or keep the default user-local path.
4. Finish the wizard. A Start menu shortcut is created; a desktop shortcut is optional.

The installer is per-user and does not normally need administrator permissions. On first application launch, the launcher checks for the Microsoft Visual C++ Redistributable x64. If it is missing or outdated, Windows displays a standard UAC prompt to install the official Microsoft runtime bundled with the app.

### First launch and model download

Whisper model weights are not part of the installer. Start kranval audio, keep the computer connected to the internet, and download a model in the app. **Whisper Small** is selected by default and is recommended for most users. For a GTX 1650 (4 GB VRAM), use Small. Base is faster and lighter but less accurate. Larger models automatically fall back to CPU when VRAM is insufficient.

After the model has downloaded, recognition runs locally. Audio and video files are not uploaded to a cloud transcription service.

### SmartScreen and publisher warning

The current Setup preview is not signed with a kranval code-signing certificate. SmartScreen may therefore show an unknown-publisher warning. Verify the files with SHA256SUMS.txt before running them. Do not disable Microsoft Defender or Windows security globally.

### Uninstall

Open Windows Settings → Apps → Installed apps, select **kranval audio**, and click Uninstall. Downloaded Whisper model caches are stored separately under the current user's profile and are not removed automatically.

## Русский

### Скачай все файлы установщика

Открой [Windows preview-релиз](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview) и скачай:

- \`kranval-audio-1.2.0-windows-x64-setup.exe\`
- \`kranval-audio-1.2.0-windows-x64-setup-1.bin\`
- \`kranval-audio-1.2.0-windows-x64-setup-2.bin\`
- \`SHA256SUMS.txt\`

Setup EXE и оба BIN-тома обязательны. Положи их в одну папку. При необходимости установщик сам запросит следующий том. Не переименовывай файлы.

### Проверь загрузку

В PowerShell выполни:

~~~powershell
Get-FileHash .\kranval-audio-1.2.0-windows-x64-setup.exe -Algorithm SHA256
Get-FileHash .\kranval-audio-1.2.0-windows-x64-setup-1.bin -Algorithm SHA256
Get-FileHash .\kranval-audio-1.2.0-windows-x64-setup-2.bin -Algorithm SHA256
~~~

Сравни значения с соответствующими строками в \`SHA256SUMS.txt\`.

### Запусти установку

1. Убедись, что все три файла установщика лежат в одной папке.
2. Дважды щёлкни по \`kranval-audio-1.2.0-windows-x64-setup.exe\`.
3. Выбери папку установки или оставь предложенный путь в профиле пользователя.
4. Заверши мастер. Ярлык в меню «Пуск» создаётся автоматически; ярлык на рабочем столе можно включить отдельно.

Установка выполняется для текущего пользователя и обычно не требует прав администратора. При первом запуске приложения launcher проверит Microsoft Visual C++ Redistributable x64. Если компонента нет или его версия устарела, Windows покажет стандартный запрос UAC для установки официального runtime Microsoft, включённого в комплект.

### Первый запуск и загрузка модели

Веса Whisper не входят в установщик. Запусти kranval audio, подключи компьютер к интернету и загрузи модель прямо в приложении. По умолчанию выбрана **Whisper Small** — рекомендуемый вариант для большинства пользователей. Для GTX 1650 с 4 ГБ VRAM выбирай Small. Base легче и быстрее, но менее точная. Более крупные модели автоматически переходят на CPU, если видеопамяти недостаточно.

После загрузки модели распознавание выполняется локально. Аудио- и видеофайлы не отправляются в облачный сервис транскрибации.

### Предупреждение SmartScreen

Текущая preview-сборка Setup не подписана сертификатом издателя kranval. Поэтому SmartScreen может показать предупреждение о неизвестном издателе. Перед запуском проверь файлы по SHA256SUMS.txt. Не отключай Microsoft Defender или защиту Windows целиком.

### Удаление

Открой **Параметры Windows → Приложения → Установленные приложения**, найди **kranval audio** и нажми «Удалить». Скачанные веса Whisper находятся отдельно в пользовательском кеше и автоматически не удаляются.
