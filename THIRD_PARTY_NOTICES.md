# Сторонние компоненты и уведомления о лицензиях

Исходный код kranval audio распространяется по лицензии MIT. Сторонние компоненты, которые используются приложением или включаются в его сборки, сохраняют собственные лицензии. Условия распространения бинарных зависимостей не заменяются лицензией этого репозитория. Это перечень компонентов, а не юридическое заключение.

## macOS

Сборка macOS включает переносимый CPython, Whisper, PyTorch, MLX, Qwen3-ASR и fallback-декодер FFmpeg 8.1.4. AVFoundation используется в первую очередь; FFmpeg включается для форматов, которые не декодируются системными средствами macOS. FFmpeg собирается из официального исходного архива с отключёнными GPL, nonfree и version3-компонентами. В релизе публикуются соответствующий исходный архив, PGP-подпись и ключ.

## Windows 1.3.0 — компоненты и статус

| Компонент | Версия | Назначение | Лицензия/условия |
|---|---:|---|---|
| CPython | 3.12.10 | Встроенный интерпретатор | PSF-2.0 и уведомления компонентов |
| Faster-Whisper | 1.2.1 | Распознавание речи | MIT |
| CTranslate2 | 4.4.0 | CPU/GPU inference | MIT |
| PyAV | 18.1.1 | Python bindings для FFmpeg | BSD-3-Clause для PyAV source; вложенные FFmpeg DLL имеют отдельные лицензии |
| PySide6-Essentials / shiboken6 | 6.12.1 | Qt UI и Python bindings | LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only |
| Hugging Face Hub | 2.6.0 | Загрузка моделей и кеш | Apache-2.0 |
| NumPy | 2.5.5 | Численные вычисления | BSD-3-Clause и bundled component notices |
| ONNX Runtime | 1.32.0 | Зависимость Faster-Whisper | MIT и ThirdPartyNotices |
| 7-Zip 7zr | 26.06 | BCJ2-распаковка дополнительного CUDA runtime | 7zr header указывает Public domain; upstream source and release are linked below |

## PyAV / FFmpeg binary wheels

Windows PyAV wheel содержит bundled FFmpeg и сторонние codec DLL. В фактически установленном wheel `av-18.1.1-cp311-abi3-win_amd64.whl` обнаружены FFmpeg 8.1.3 DLL, а также x264 и x265. Upstream vendor build `pyav-ffmpeg 8.1.3-1` включает x264/x265 и version3-компоненты. Поэтому нельзя описывать весь набор как BSD-only или LGPL-only, не установив точный режим лицензирования каждой вложенной DLL и условия downstream redistribution.

Источники: [PyAV installation](https://pyav.basswood-io.com/docs/stable/overview/installation.html), [PyAV wheel](https://pypi.org/project/av/18.1.1/), [PyAV FFmpeg vendor build](https://github.com/PyAV-Org/pyav-ffmpeg/tree/8.1.3-1).

Публичное распространение Windows Setup остаётся заблокированным до выбора GPL/version3-compatible route с полными source materials and notices либо пересборки FFmpeg без GPL/version3-компонентов с повторными функциональными тестами.

## Qt / PySide6 / Shiboken

Metadata для PySide6-Essentials 6.12.1 и shiboken6 6.12.1 указывает `LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only`. Для LGPL distribution нужно комплектовать соответствующие лицензии и уведомления, предоставить исходники и обеспечить замену/перелинковку библиотек. Точный способ выполнения этих обязательств для Windows Setup ещё подлежит проверке. Коммерческие варианты условий доступны у Qt: https://www.qt.io/terms-conditions.

## NVIDIA CUDA / cuDNN (не входят в основной Setup)

По запросу пользователя приложение может загрузить дополнительный архив CUDA 12 / cuDNN 8.9.7. Он размещён в стороннем репозитории, а не на сайте NVIDIA:

- Архив: `cuBLAS.and.cuDNN_CUDA12_win_v1.7z`
- Размер: 469 128 837 байт
- SHA-256: `00e172183be7ec42f31cf00a41af60c26db8185acf7ca18291f507b72ea46017`
- URL: https://github.com/Purfview/whisper-standalone-win/releases/download/libs/cuBLAS.and.cuDNN_CUDA12_win_v1.7z

Приложение проверяет SHA-256 архива и каждой DLL. В проверенном архиве две cuDNN inference DLL имеют Authenticode-подпись NVIDIA Corporation; две cuBLAS DLL в этом asset не подписаны Authenticode. Это не заменяет официальное подтверждение provenance и условий распространения.

Перед установкой пользователь получает ссылку на [CUDA 12.4.1 EULA](https://docs.nvidia.com/cuda/archive/12.4.1/eula/index.html) и [cuDNN 8.9 SLA](https://docs.nvidia.com/deeplearning/cudnn/archives/cudnn-896/pdf/cuDNN-SLA.pdf). Не включай runtime в публичный Setup до подтверждения всех условий и материалов.

## 7-Zip 7zr

Build script скачивает `7zr.exe` 26.06 из официального [релиза ip7z/7zip](https://github.com/ip7z/7zip/releases/tag/26.06), размер 600 064 байта, SHA-256 `e80db2dad715a6c5adabe292d31ed54e11f4e9b99ca349827b50573b175891bc`. В заголовке этого конкретного 7zr executable указано Public domain. Исходники и upstream release доступны по ссылке выше.

## Модели

Веса моделей скачиваются только по запросу пользователя и не включаются в установщики.

| Модель | Источник | Лицензия upstream |
|---|---|---|
| Whisper Base, Small, Medium, Large-v3, Large-v3 Turbo | Репозитории моделей Whisper на Hugging Face | Условия соответствующей модели и проекта Whisper |
| Qwen3-ASR 0.6B / 1.7B | Hugging Face Qwen | Apache-2.0 |

Перед повторным распространением моделей проверь текущую лицензию и карточку именно той версии модели, которую приложение скачивает.

## Как читать эти уведомления

- Лицензия исходного кода проекта не заменяет лицензии зависимостей и вложенных бинарных компонентов.
- Метаданные `License` в wheel не обязательно отражают лицензии всех вложенных бинарных библиотек.
- При обновлении зависимостей, FFmpeg, CUDA или моделей нужно обновить список компонентов и повторить проверку.
