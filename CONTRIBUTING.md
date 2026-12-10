# Участие в разработке

Спасибо за интерес к kranval audio. Проект содержит две платформенные реализации с общим набором моделей Whisper и локальным принципом обработки: SwiftUI/MLX для macOS и PySide6/Faster-Whisper для Windows.

## Перед созданием issue

Укажи:
- версию приложения и операционную систему;
- для Windows — версию Windows, архитектуру, модель и используемый режим CPU/NVIDIA;
- для macOS — модель Mac и версию macOS;
- выбранную модель и язык;
- точные шаги воспроизведения проблемы.

Перед отправкой логов и скриншотов обязательно удали имена, сведения о пациентах, личные данные, приватные записи, расшифровки, токены и пароли.

## Сборка macOS

На Apple Silicon Mac с macOS 14+:

```bash
Scripts/build_python_runtime.sh
Scripts/build_app.sh
Scripts/package_dmg.sh
```

## Сборка Windows

Требуются Windows x64, Python 3.12 x64, Microsoft Visual C++ Redistributable x64 и Inno Setup 7.

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Windows\build.ps1
```

Если компилятор Inno Setup находится в нестандартном каталоге, перед запуском задай `ISCC_PATH`. Подробности — в [Windows/README.md](Windows/README.md).

## Проверки перед pull request

### Python backend

```bash
python -m py_compile Backend/backend.py Backend/model_manager.py
python -m unittest discover -s tests -v
```

### macOS

Проверь синтаксис сборочных скриптов, plist и компиляцию Swift для macOS 14 / arm64. Смотри workflow в `.github/workflows/ci.yml`.

### Windows

- Smoke test встроенного CPython и импортов PyAV, CTranslate2, Faster-Whisper и PySide6.
- Чистая установка Setup на тестовую машину.
- Проверка GUI и создания ярлыков, включая значок.
- Реальное CPU-распознавание на тестовой записи.
- NVIDIA проверяй отдельно на машине с совместимым драйвером и фиксируй результат, не выводи поддержку GPU из одного факта обнаружения устройства.

## Pull requests

- Держи изменения небольшими и объясняй пользовательский эффект.
- Указывай команды и результаты проверок.
- Не добавляй в Git build-каталоги, виртуальные окружения, модели, кеши, записи, расшифровки и персональные данные.
- Не коммить API-ключи, токены, пароли и конфигурацию с секретами.
- Для бинарных зависимостей добавляй точные версии, источники, лицензии и инструкции по получению соответствующего исходного кода.
