# kranval audio — Windows: сборка и устройство

Windows-версия kranval audio предназначена для локальной расшифровки аудио и видео в Windows 10/11 x64. Интерфейс реализован на PySide6, распознавание — Faster-Whisper поверх CTranslate2. Медиа читает PyAV; приложение не запускает отдельный `ffmpeg.exe` и не создаёт промежуточный WAV-файл.

## Состояние Windows 1.3.0

Локальная тестовая сборка 1.3.0 собрана, установщик и значки проверены, пользователь подтвердил запуск на нескольких компьютерах.

| Показатель | Результат |
|---|---:|
| Setup EXE | 139 464 200 байт |
| Размер Setup | 133,00 МиБ |
| Чистая установка | около 530 МиБ |
| Whisper Base | около 141 МиБ, скачивается отдельно |
| Дополнительный CUDA runtime | около 447 МиБ, скачивается по запросу |

Публичная публикация Setup отложена до завершения проверки лицензий бинарных библиотек, поставляемых с PyAV, и происхождения CUDA runtime. Подробности и источники — [аудит Windows-релиза](../docs/WINDOWS-RELEASE-AUDIT.md).

Не используй старый [Windows 1.2.0 preview](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview): в нём отсутствуют необходимые части установщиков.

## Состав пакета

- PySide6-Essentials 6.12.1 — интерфейс.
- CPython 3.12.10 — встроенный runtime.
- Faster-Whisper 1.2.1 и CTranslate2 4.4.0 — CPU-распознавание.
- PyAV 18.1.1 — чтение аудио и видео.
- Hugging Face Hub — загрузка выбранных моделей.
- Microsoft Visual C++ Redistributable x64 — официальный установщик включён и проверяется при первом запуске.

Веса моделей, PyTorch, CUDA и cuDNN не входят в основной Setup. Qwen3-ASR и MLX в Windows-сборке отсутствуют.

## Модели

Модель выбирается в приложении. Веса скачиваются отдельно из репозиториев Hugging Face и сохраняются в пользовательском кеше.

| Код | Модель |
|---|---|
| `whisper-base` | Whisper Base |
| `whisper-small` | Whisper Small (рекомендуемая) |
| `whisper-medium` | Whisper Medium |
| `whisper-turbo` | Whisper Large-v3 Turbo |
| `whisper-large` | Whisper Large-v3 |

Репозитории и ревизии моделей закреплены в `Backend/model_manager.py`. При загрузке приложение проверяет структуру snapshot и наличие файла весов.

## NVIDIA runtime

По умолчанию приложение работает на CPU. Кнопка «Подключить NVIDIA» запускает проверку драйвера и совместимых DLL. Требуется NVIDIA driver 528.33 или новее. Приложение может использовать уже установленные CUDA 12/cuDNN 8 или предложить отдельную загрузку архива примерно 447 МиБ. Полный CUDA Toolkit не требуется.

При ошибке инициализации GPU распознавание должно оставаться доступным на CPU. До публикации необходимо завершить отдельную проверку происхождения, контрольной суммы и условий распространения архива, а также протестировать установку и inference на поддерживаемом драйвере.

## Сборка из исходников

### Требования

- Windows x64.
- Python 3.12 x64 для среды сборки.
- Microsoft Visual C++ Redistributable x64.
- Inno Setup 7.
- Подключение к интернету для загрузки закреплённых пакетов и embedded CPython.

### Сборка

Из PowerShell в корне репозитория:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Windows\build.ps1
```

Если Inno Setup установлен в нестандартный каталог, задай полный путь к компилятору:

```powershell
$env:ISCC_PATH = "D:\Tools\InnoSetup7\ISCC.exe"
.\Windows\build.ps1
```

Сборщик:
1. Создаёт изолированное окружение инструментов сборки.
2. Загружает embedded CPython 3.12.
3. Устанавливает закреплённые зависимости из `Windows/requirements.txt`.
4. Удаляет тесты, статические библиотеки и кеши, не требуемые для выполнения.
5. Копирует backend, интерфейс, ресурсы и Microsoft VC++ Redistributable.
6. Генерирует многосегментный ICO из `Resources/kranval-icon.png`.
7. Собирает нативный launcher с иконкой и запускает smoke test импортов.
8. Создаёт portable ZIP и один Setup EXE через Inno Setup.

Артефакты появляются в `dist/`, Setup — в `dist/installer/`.

### Проверки перед передачей сборки

```powershell
# Версии runtime
.\dist\kranval audio\python\python.exe -c "import av, ctranslate2, faster_whisper; print(av.__version__, ctranslate2.__version__, faster_whisper.__version__)"

# Проверка сборки интерфейса/оконного процесса выполняется отдельно
# Тест реального распознавания — с уже скачанной моделью и тестовой записью.
```

Для каждого релизного кандидата зафиксируй размер Setup, SHA-256, результат чистой установки, запуск GUI и реальное CPU-распознавание. Проверки NVIDIA указывай отдельно; не делай вывод о поддержке GPU только по успешному импорту CTranslate2.

## Файлы проекта

- `Windows/kranval_audio.py` — GUI, выбор модели, CPU/GPU и запуск backend.
- `Windows/gpu_runtime.py` — необязательная загрузка CUDA runtime.
- `Windows/launcher.py` — нативный launcher.
- `Windows/build.ps1` — сборка runtime, приложения и Setup.
- `Windows/installer.iss` — Inno Setup, значки и ярлыки.
- `Backend/backend.py` — распознавание Faster-Whisper/CTranslate2.
- `Backend/model_manager.py` — загрузка и проверка моделей.
- `Windows/requirements.txt` — зафиксированный набор Python-зависимостей.
