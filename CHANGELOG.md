# История изменений

Версии macOS и Windows пока нумеруются отдельно: значение в корневом файле `VERSION` используется сборкой macOS. Версия Windows задаётся в `Windows/installer.iss`.

## Windows 1.3.0 — preview, исходный кандидат и CUDA-путь проверены; Setup не опубликован

- Windows-порт переведён с PyTorch/Whisper на Faster-Whisper 1.2.1 и CTranslate2 4.9.2.
- Для чтения медиа используется PyAV 18.1.1.
- Основной установщик CPU-first: CUDA и веса моделей не входят в Setup.
- Добавлен опциональный CUDA 12/cuDNN 8 runtime с проверкой SHA-256 архива и DLL.
- Для распаковки BCJ2 используется официальный 7-Zip 7zr 26.06 вместо py7zr.
- NVIDIA detection ищет `nvidia-smi.exe` в PATH, `%WINDIR%\System32` и штатном каталоге NVSMI.
- Backend выполняет загрузку cuBLAS/cuDNN DLL до запуска модели и переключается на CPU при ошибке preflight.
- CTranslate2 обновлён до 4.9.2 (без runtime-зависимости от setuptools); пользовательский runtime больше не содержит setuptools или py7zr. Runtime и build зависимости полностью закреплены в lock-файлах; pip-audit не выявил известных уязвимостей в этих наборах.
- GPU inference проверен на GTX 1650 4 ГБ с драйвером 621.47, CTranslate2 4.9.2, Faster-Whisper 1.2.1 и Whisper Base.
- Публичный Setup не выпускается до закрытия лицензионных и provenance-вопросов PyAV/FFmpeg/x264/x265, Qt и NVIDIA runtime.

## macOS 1.1.0

- Приложение переименовано в kranval audio; bundle identifier сохранён для совместимости обновлений.
- В приложение встроен переносимый CPython 3.12 и runtime Whisper, PyTorch, MLX и Qwen3-ASR.
- Для чтения медиа сначала используется AVFoundation, затем встроенный LGPL-only FFmpeg 8.1.4.
- Удалены обязательные шаги установки Homebrew/Python/FFmpeg и отдельный Terminal installer.
- Веса моделей загружаются из приложения после выбора модели.
- Обновлены лицензии, конфиденциальность, архитектура и release workflow.

## macOS 1.0.0 — initial public release candidate

- Нативный интерфейс SwiftUI для локальной расшифровки аудио и видео.
- Whisper Base, Medium, Large-v3 и Large-v3 Turbo.
- Qwen3-ASR 0.6B и 1.7B через Apple MLX.
- Загрузка моделей с прогрессом и проверкой кеша.
- Редактирование расшифровки и экспорт UTF-8 TXT.
