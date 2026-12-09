# kranval

<p align="center">
  <img src="Resources/kranval-icon.png" alt="kranval icon" width="160">
</p>

kranval — локальная расшифровка аудио и видео на macOS. Распознавание выполняется на Mac; исходные записи не отправляются в облачный сервис транскрибации.

| Платформа | Apple Silicon (M1 и новее) · macOS 14+ |
| Версия | 1.0.0 |
| Интерфейс | SwiftUI |
| Движки | OpenAI Whisper и Qwen3-ASR (MLX) |

[English README](README.md)

## Возможности

- Перетаскивание файлов и выбор через Finder.
- Whisper Base, Medium, Large-v3 и Large-v3 Turbo.
- Qwen3-ASR 0.6B и 1.7B на Apple Silicon через MLX.
- Отдельная загрузка моделей с отображением прогресса и проверкой наличия в кеше.
- Русский, английский и автоматическое определение языка.
- Редактирование результата, копирование и сохранение UTF-8 TXT рядом с исходным файлом.
- Локальная обработка после загрузки выбранной модели.

## Установка готового приложения

Скачай DMG со страницы [GitHub Releases](https://github.com/kranval/kranval-audio-transcriber/releases). Первая публичная сборка имеет ad-hoc-подпись и **не нотариализована Apple**; при первом запуске Gatekeeper покажет предупреждение. Отключать Gatekeeper целиком не нужно. Подробные шаги описаны в [инструкции по установке и разрешению запуска](docs/INSTALL.md).

В DMG находятся само приложение и `Install dependencies.command`. Скрипт через Homebrew установит Python 3.12 и FFmpeg, затем создаст изолированное Python-окружение приложения. Файлы моделей скачиваются отдельно после выбора модели в kranval.

## Требования

- Mac с Apple Silicon (M1 или новее).
- macOS 14 или новее.
- Homebrew для Python 3.12 и FFmpeg.
- Интернет для установки зависимостей и первой загрузки моделей.

Среда приложения и Python располагается в:

    ~/Library/Application Support/kranval/

Веса моделей хранятся в стандартных пользовательских кешах:

- Whisper: ~/.cache/whisper
- Qwen: кеш Hugging Face Hub в ~/.cache/huggingface

Веса моделей, Python-окружения и пользовательские записи не входят в Git-репозиторий или DMG.

## Сборка из исходников

    git clone https://github.com/kranval/kranval-audio-transcriber.git
    cd kranval-audio-transcriber

    Scripts/bootstrap_dev.sh
    Scripts/build_app.sh
    open build/kranval.app

Для создания локального DMG:

    Scripts/package_dmg.sh

Сборка из исходников подписывается ad-hoc и предназначена для разработки. Публичный DMG создаётся отдельным release-процессом: Developer ID, Hardened Runtime и нотариализация Apple. В GitHub Releases также публикуются SBOM в формате CycloneDX и SHA256-контрольные суммы. См. docs/release-checklist.md и docs/release-secrets.md.

## Загрузка моделей

Выбери модель в kranval и нажми "Загрузить модель". Приложение проверяет кеш, скачивает отсутствующие файлы, показывает прогресс и проверяет контрольную сумму Whisper. Файлы Qwen загружаются через Hugging Face Hub.

Подробности: docs/model-downloads.md.

## Конфиденциальность и лицензия

- Исходные аудио- и видеофайлы обрабатываются локально и не отправляются на сервер распознавания.
- Для загрузки моделей приложение подключается к серверам OpenAI и Hugging Face.
- Исходный код kranval распространяется по MIT.
- Сторонние библиотеки и модели сохраняют собственные лицензии.

Подробнее: PRIVACY.md, LICENSE и THIRD_PARTY_NOTICES.md.

## Структура проекта

    Sources/          SwiftUI-приложение
    Backend/          Python-код распознавания и управления моделями
    Scripts/          Установка среды, сборка, упаковка и релиз
    Resources/        Метаданные app bundle и исходная иконка
    docs/             Архитектура, лицензирование и релизы
    .github/          CI, автоматизация релизов, Dependabot и шаблоны issues

## Участие в разработке

См. CONTRIBUTING.md. Не добавляй в репозиторий записи, расшифровки, веса моделей, кеши, персональные данные или учётные данные.
