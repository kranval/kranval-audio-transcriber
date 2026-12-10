# Windows installation / Установка Windows

> **Important: the Windows preview is not ready to install yet.** The public release is still missing required BIN volumes and the complete NVIDIA asset set. Do not download or run the installer until all listed files are present.
>
> **Важно: Windows preview пока не готов к установке.** В публичном релизе ещё нет обязательных BIN-томов и полного NVIDIA-комплекта. Не скачивай и не запускай установщик до появления всех перечисленных файлов.

This guide applies to the **kranval audio 1.2.0 Windows x64 preview**.

## English

### Choose an edition

There are two editions. Download only one complete set.

**CPU edition**
- Installed app: about 0.89 GB.
- Download: about 279 MiB.
- Works without an NVIDIA GPU or CUDA driver.

**NVIDIA CUDA edition**
- Installed app: about 4.73 GB.
- Download: about 2.47 GB.
- Includes PyTorch with CUDA 11.8 for supported NVIDIA GPUs.

Open the [Windows preview release](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview).

### CPU edition — download

- \`kranval-audio-1.2.0-windows-x64-cpu-setup.exe\`
- \`kranval-audio-1.2.0-windows-x64-cpu-setup-1.bin\`
- \`SHA256SUMS.txt\`

### NVIDIA edition — download

- \`kranval-audio-1.2.0-windows-x64-setup.exe\`
- \`kranval-audio-1.2.0-windows-x64-setup-1.bin\`
- \`kranval-audio-1.2.0-windows-x64-setup-2.bin\`
- \`SHA256SUMS.txt\`

Keep the Setup EXE and all matching BIN volumes together in the same folder. Do not mix CPU and NVIDIA files or rename the volumes.

### Verify downloads

Use PowerShell to calculate SHA-256 for each downloaded file and compare it with the matching line in SHA256SUMS.txt. Example for the CPU edition:

~~~powershell
Get-FileHash .\kranval-audio-1.2.0-windows-x64-cpu-setup.exe -Algorithm SHA256
Get-FileHash .\kranval-audio-1.2.0-windows-x64-cpu-setup-1.bin -Algorithm SHA256
~~~

For the NVIDIA edition, check the NVIDIA Setup EXE and both NVIDIA BIN volumes.

### Run Setup

1. Keep all files for the selected edition in one folder.
2. Double-click the matching Setup EXE.
3. Choose the install location or keep the default user-local path.
4. Finish the wizard. A Start menu shortcut is created; a desktop shortcut is optional.

The installer is per-user and does not normally need administrator permissions. On first application launch, the launcher checks for the Microsoft Visual C++ Redistributable x64. If it is missing or outdated, Windows displays a standard UAC prompt to install the official Microsoft runtime bundled with the app.

### First launch and model download

Whisper model weights are not part of either installer. Start kranval audio, keep the computer connected to the internet, and download a model in the app. **Whisper Small** is selected by default and recommended for most users. For a GTX 1650 (4 GB VRAM), use the NVIDIA edition with Small. The CPU edition performs recognition on the processor.

After the model has downloaded, recognition runs locally. Audio and video files are not uploaded to a cloud transcription service.

### SmartScreen and publisher warning

The current Setup preview is not signed with a kranval code-signing certificate. SmartScreen may therefore show an unknown-publisher warning. Verify the files with SHA256SUMS.txt before running them. Do not disable Microsoft Defender or Windows security globally.

### Uninstall

Open Windows Settings → Apps → Installed apps, select **kranval audio**, and click Uninstall. Downloaded Whisper model caches are stored separately under the current user's profile and are not removed automatically.

## Русский

### Выбери редакцию

Есть две версии. Скачай только один полный комплект файлов.

**CPU-версия**
- Установленная программа: около 0,89 ГБ.
- Загрузка: около 279 МиБ.
- Работает без видеокарты NVIDIA и драйвера CUDA.

**NVIDIA CUDA-версия**
- Установленная программа: около 4,73 ГБ.
- Загрузка: около 2,47 ГБ.
- Включает PyTorch с CUDA 11.8 для совместимых видеокарт NVIDIA.

Открой [Windows preview-релиз](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview).

### CPU-версия — скачай

- \`kranval-audio-1.2.0-windows-x64-cpu-setup.exe\`
- \`kranval-audio-1.2.0-windows-x64-cpu-setup-1.bin\`
- \`SHA256SUMS.txt\`

### NVIDIA-версия — скачай

- \`kranval-audio-1.2.0-windows-x64-setup.exe\`
- \`kranval-audio-1.2.0-windows-x64-setup-1.bin\`
- \`kranval-audio-1.2.0-windows-x64-setup-2.bin\`
- \`SHA256SUMS.txt\`

Положи Setup EXE и все соответствующие ему BIN-тома в одну папку. Не смешивай файлы CPU и NVIDIA-версий и не переименовывай тома.

### Проверь загрузку

В PowerShell вычисли SHA-256 каждого скачанного файла и сравни с соответствующей строкой в SHA256SUMS.txt. Пример для CPU-версии:

~~~powershell
Get-FileHash .\kranval-audio-1.2.0-windows-x64-cpu-setup.exe -Algorithm SHA256
Get-FileHash .\kranval-audio-1.2.0-windows-x64-cpu-setup-1.bin -Algorithm SHA256
~~~

Для NVIDIA-версии проверь NVIDIA Setup EXE и оба NVIDIA BIN-тома.

### Запусти установку

1. Убедись, что все файлы выбранной версии лежат в одной папке.
2. Дважды щёлкни по соответствующему Setup EXE.
3. Выбери папку установки или оставь предложенный путь в профиле пользователя.
4. Заверши мастер. Ярлык в меню «Пуск» создаётся автоматически; ярлык на рабочем столе можно включить отдельно.

Установка выполняется для текущего пользователя и обычно не требует прав администратора. При первом запуске приложения launcher проверит Microsoft Visual C++ Redistributable x64. Если компонента нет или его версия устарела, Windows покажет стандартный запрос UAC для установки официального runtime Microsoft, включённого в комплект.

### Первый запуск и загрузка модели

Веса Whisper не входят ни в один из установщиков. Запусти kranval audio, подключи компьютер к интернету и загрузи модель прямо в приложении. По умолчанию выбрана **Whisper Small** — рекомендуемый вариант для большинства пользователей. Для GTX 1650 с 4 ГБ VRAM выбирай NVIDIA-версию и Small. CPU-версия выполняет распознавание на процессоре.

После загрузки модели распознавание выполняется локально. Аудио- и видеофайлы не отправляются в облачный сервис транскрибации.

### Предупреждение SmartScreen

Текущие preview-сборки Setup не подписаны сертификатом издателя kranval. Поэтому SmartScreen может показать предупреждение о неизвестном издателе. Перед запуском проверь файлы по SHA256SUMS.txt. Не отключай Microsoft Defender или защиту Windows целиком.

### Удаление

Открой **Параметры Windows → Приложения → Установленные приложения**, найди **kranval audio** и нажми «Удалить». Скачанные веса Whisper находятся отдельно в пользовательском кеше и автоматически не удаляются.
