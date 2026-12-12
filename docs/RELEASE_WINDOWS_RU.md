# kranval audio 1.3.0 — тестовый кандидат для Windows x64

## Состав

- Встроенный CPython 3.12.16.
- Faster-Whisper 1.2.1, CTranslate2 4.4.0 и NumPy 2.5.5.
- PyAV намеренно исключён. FFmpeg 9.1 декодирует аудио в 16 kHz mono float32 PCM; NumPy-массив передаётся в Faster-Whisper.
- Уменьшенная поставка Qt 6.12.1 с модулями Widgets и Windows platform plugin, которые использует приложение.
- Веса Whisper не входят в установщик и скачиваются отдельно.
- CUDA/cuDNN не входят в базовый Setup. NVIDIA runtime загружается только после явного согласия пользователя с условиями NVIDIA.
- Полный пакет notices для FFmpeg устанавливается в `ThirdPartyLicenses/FFmpeg/`: 115 файлов, включая матрицу компонентов, provenance и патентные уведомления.

## Проверки на сборочной машине

| Проверка | Результат |
|---|---|
| Полный набор unit/regression тестов | 48/48 PASS |
| Python compileall (`Windows`, `Backend`, `tests`) | PASS |
| Синтаксис `Windows/build.ps1` | PASS |
| `git diff --check` | PASS |
| Сборка Windows из закреплённых и проверенных по хэшу входных файлов | PASS |
| Проверка размера и SHA-256 FFmpeg-архива | PASS |
| Патчи совместимости CTranslate2 и Faster-Whisper | PASS; результат совпал с ранее проверенной установленной версией |
| Runtime без PyAV | PASS; нет пакета `av` и его dist-info |
| Очистка FFmpeg runtime | PASS; `ffplay.exe` отсутствует |
| Запуск и закрытие окна приложения | PASS |
| Whisper Base на CPU | PASS |
| Whisper Base на NVIDIA GPU | PASS — GTX 1650, драйвер 621.47, CUDA выбрана явно, без fallback на CPU |
| Компиляция Inno Setup | PASS |
| Тихая установка в отдельный каталог | PASS |
| FFmpeg notices после установки | PASS — присутствуют все 115 файлов |
| Запуск и закрытие установленного приложения | PASS |
| CPU inference из установленной копии | PASS |
| CUDA inference из установленной копии | PASS — backend сообщил об использовании NVIDIA GPU |
| Удаление тестовой копии | PASS — каталог приложения удалён, кеш моделей сохранён |

Проверки inference выполнялись на короткой синтетической русской речи. Они подтверждают работу декодирования, inference и GPU-пути, но не оценивают точность распознавания. На независимых Windows/NVIDIA-компьютерах тесты пока не выполнялись.

## Финальные артефакты

| Файл | Размер | SHA-256 |
|---|---:|---|
| `kranval-audio-1.3.0-windows-x64-setup.exe` | 132 563 563 байт | `37630a6027f9cf86e8880a5ae87bb8fe2e025c658ff6017d9bb52b7d85213d78` |
| `kranval-audio-1.3.0-ffmpeg-license-notices.zip` | 353 282 байта | `c75af4adf8a855ef0ba98d97e80178b4ea85d5a18c8612d8afe58f2d1afd7e3e` |
| `kranval-audio-1.3.0-qt-source.zip` | 69 778 635 байт | `66b1af930c26d6a43f6ca12124acdf41cb01217e83508d9dd7b45fb45028bd97` |
| `kranval-audio-1.3.0-ffmpeg-source.zip` | 18 344 427 байт | `5db4ac32578fd624e3fa5e47caf8316be93924f3d214dd583e4e45e67c7e7d43` |

Setup не подписан сертификатом издателя. Windows SmartScreen может показать предупреждение о неизвестном издателе. Перед запуском сверяйте SHA-256 с `SHA256SUMS.txt`.

## Лицензии FFmpeg и границы аудита

Сборка FFmpeg сообщает LGPL-3-or-later, использует `--enable-version3` и не включает GPL/nonfree режимы; x264/x265 отключены. Установщик содержит upstream license/copyright notices, точную конфигурацию, закреплённые source references, матрицу компонентов и найденные патентные уведомления в `ThirdPartyLicenses/FFmpeg/`. Тот же комплект из 115 файлов подготовлен отдельным ZIP.

Это технический пакет происхождения исходников и уведомлений, а не полный byte-level SBOM и не юридическое заключение. Точная цепочка статической линковки, исключения на уровне отдельных файлов и все патентные права на кодеки установлены не полностью. Отдельные вопросы остаются по LCEVC, HEVC/VVC, AVS3/APV, source-built OpenH264 и AMD AMF; AOMedia patent notice не распространяется автоматически на все кодеки. Нельзя называть FFmpeg-поставку свободной от патентных рисков или полностью очищенной по патентам. См. [FFmpeg license audit](FFMPEG-LICENSE-AUDIT.md) и установленный `ThirdPartyLicenses/FFmpeg/README.md`.

## Статус выпуска

Это остаётся **тестовым кандидатом**. Сборка, установщик и notices прошли проверки на сборочной машине, но ещё нужны тесты на независимых целевых компьютерах и юридическая оценка неразрешённых патентных вопросов по кодекам. GitHub release следует оставить черновиком; пока не сливать этот кандидат в `main` и не публиковать как финальный продукт без ограничений.
