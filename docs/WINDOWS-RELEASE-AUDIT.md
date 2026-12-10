# Аудит Windows-релиза 1.3.0

Документ фиксирует воспроизводимые проверки и оставшиеся блокеры. Это технический аудит, не юридическое заключение.

## Функциональные тесты

| Проверка | Результат |
|---|---|
| Один Setup EXE без BIN-томов (предыдущий тестовый кандидат) | Пройдено |
| Размер предыдущего Setup | 139 464 200 байт (133,00 МиБ) |
| SHA-256 предыдущего Setup | `07454103A75EB8975E658623394375A919CFE5E3CC2B90F964F233D7011B7E09` |
| Значок EXE и Setup | Проверено |
| Создание окна Qt | Пройдено |
| CPU smoke test | Пройдено |
| Русское CPU-распознавание на тестовой записи | Пройдено |
| NVIDIA driver discovery на Windows 11 Pro | Пройдено: `nvidia-smi.exe` найден в `%WINDIR%\System32` |
| GTX 1650 / драйвер 621.47 | Обнаружена, 4 ГБ VRAM |
| CTranslate2 4.9.2 | `get_cuda_device_count() = 1` |
| Whisper Base CUDA model load | Пройдено |
| GPU inference на русской синтетической записи с CTranslate2 4.9.2 | Пройдено: загрузка модели 1,37 с, inference 1,93 с; качество текста ограничено синтетическим голосом |
| Проверка зависимостей | Пройдена: pip-audit не обнаружил известных уязвимостей в runtime и build lock-файлах |

GPU-тест выполнялся на одной конкретной системе и не является гарантией для всех видеокарт, драйверов и размеров Whisper-моделей.

## Исправленные проблемы GPU-пути

Исходный загрузчик:
1. Искал `nvidia-smi` в PATH и NVSMI, но не проверял напрямую `%WINDIR%\System32`.
2. Неверно требовал `cudnn64_8.dll` внутри архива: архив содержит split DLL `cudnn_ops_infer64_8.dll` и `cudnn_cnn_infer64_8.dll`; базовая DLL идёт с CTranslate2.
3. Использовал `py7zr`, который не поддерживает BCJ2-фильтр данного архива.
4. Считал обнаружение CUDA-устройства достаточным признаком готовности, не загружая отдельно cuBLAS/cuDNN DLL.

В обновлённом кандидате:
- поиск драйвера включает `%WINDIR%\System32\nvidia-smi.exe`;
- обязательными считаются обе cuBLAS и обе split cuDNN DLL;
- архив, 7zr.exe и DLL проверяются по SHA-256;
- BCJ2 архив тестируется и извлекается официальным 7-Zip 7zr 26.06;
- backend загружает DLL через `ctypes.WinDLL` и вызывает CTranslate2 preflight до создания Whisper-модели;
- при неудаче preflight приложение переходит на CPU.

### Контрольные суммы CUDA runtime

Источник архива: [Purfview/whisper-standalone-win](https://github.com/Purfview/whisper-standalone-win/releases/tag/libs). Файл не размещён NVIDIA; SHA-256 закреплён после получения точного asset.

| Файл | Размер | SHA-256 |
|---|---:|---|
| `cuBLAS.and.cuDNN_CUDA12_win_v1.7z` | 469 128 837 | `00e172183be7ec42f31cf00a41af60c26db8185acf7ca18291f507b72ea46017` |
| `cublas64_12.dll` | 100 033 536 | `e40202fe4223c1cd2d2dce7beec59e1ed61c7801bd827309183be9b50e358f4c` |
| `cublasLt64_12.dll` | 473 551 360 | `2a896460bef60ed57ef32b0875812f355a6984e671d638bb632f5e8c1d7a831f` |
| `cudnn_cnn_infer64_8.dll` | 582 690 344 | `faabb0b73b6c226cf23d04d43d2050144697c58b6bb86a49e38835e80b4b6387` |
| `cudnn_ops_infer64_8.dll` | 89 759 272 | `8b9635bc926e3a412a98c3155821b8d1da5b0b9f064835e8329d94d2869951dd` |

Обе cuDNN DLL имеют действительную Authenticode-подпись NVIDIA Corporation. Две cuBLAS DLL не имеют Authenticode-подписи, хотя содержат version/product metadata NVIDIA. Это повышает требования к проверке происхождения и не заменяет проверку условий распространения.

Распаковщик 7-Zip 7zr 26.06 скачивается build-скриптом из [официального релиза](https://github.com/ip7z/7zip/releases/tag/26.06); размер 600 064 байта, SHA-256 `e80db2dad715a6c5adabe292d31ed54e11f4e9b99ca349827b50573b175891bc`.

## Аудит уязвимостей зависимостей

Исходный прямой набор включал `setuptools==78.1.0` и `py7zr==1.0.0`; pip-audit сообщил 11 известных уязвимостей в этих двух пакетах.

Изменения:
- `py7zr` удалён из runtime, так как он не поддерживает BCJ2 для используемого архива; BCJ2 распаковывает проверенный 7-Zip 7zr 26.06.
- CTranslate2 обновлён до `4.9.2`. Начиная с 4.8.2, CTranslate2 больше не требует setuptools во время выполнения; это устраняет импорт `pkg_resources`, отсутствующий в новых setuptools.
- `setuptools==84.2.1` и `pip==26.3.1` остаются только в build-lock, а не в пользовательском runtime.
- Runtime и build зависимости зафиксированы полностью в `Windows/requirements.lock.txt` и `Windows/requirements-build.lock.txt`.

Для обоих lock-файлов выполнен pip-audit на тестовой Windows-машине. Результат: **No known vulnerabilities found** (на дату проверки 11 декабря 2026 года). Это не означает отсутствия неизвестных уязвимостей; lock-файлы нужно периодически повторно проверять.

## Незакрытые юридические и provenance-блокеры

### PyAV / FFmpeg / x264 / x265

Windows использует `av==18.1.1`. Метаданные PyAV указывают BSD-3-Clause, но это не полная лицензия вложенных бинарных DLL. Фактически установленный wheel содержит FFmpeg 8.1.3 и DLL x264/x265. Публичный vendor tree PyAV `pyav-ffmpeg 8.1.3-1` подтверждает сборку FFmpeg с x264 и x265 и включением version3-компонентов.

Необходимо выбрать один проверяемый путь:
1. Получить точные source/build materials, patches и notices для всех вложенных DLL и оформить GPL/version3-compatible распространение; или
2. Пересобрать FFmpeg/PyAV без GPL/version3 кодеков, затем проверить поддержку нужных форматов и повторить аудио/видео тесты.

Источники: [PyAV installation](https://pyav.basswood-io.com/docs/stable/overview/installation.html), [PyAV 18.1.1](https://pypi.org/project/av/18.1.1/), [pyav-ffmpeg 8.1.3-1](https://github.com/PyAV-Org/pyav-ffmpeg/tree/8.1.3-1).

### Qt / PySide6 / Shiboken

`PySide6-Essentials 6.12.1` и `shiboken6 6.12.1` указывают license expression `LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only`. Для выбранного LGPL пути нужно включить соответствующие лицензии и notices, описать способ получить исходники и обеспечить возможность заменить/перелинковать соответствующие библиотеки. Это нужно отдельно проверить для установочного пакета и документации.

### NVIDIA CUDA / cuDNN

Архив скачивается из стороннего проекта, а не непосредственно из NVIDIA. Несмотря на закреплённые SHA-256 и тестовую работоспособность, необходима отдельная юридическая проверка условий распространения cuBLAS/cuDNN и подтверждение происхождения cuBLAS DLL. Для CUDA 12.4.1 и cuDNN 8.9.x применимы соответствующие архивные NVIDIA terms, а не лицензия PyAV.

Ссылки на условия: [CUDA 12.4.1 EULA](https://docs.nvidia.com/cuda/archive/12.4.1/eula/index.html), [cuDNN 8.9 SLA](https://docs.nvidia.com/deeplearning/cudnn/archives/cudnn-896/pdf/cuDNN-SLA.pdf).

## Решение о публикации

**Публичный Windows Setup 1.3.0 пока не выпускать.** CPU и GPU функциональность проверены на тестовых машинах, но лицензионные и provenance-блокеры остаются. Исходный код и документацию можно проверять и публиковать отдельно. Старый [Windows 1.2.0 preview](https://github.com/kranval/kranval-audio-transcriber/releases/tag/windows-v1.2.0-preview) остаётся неполным и непригодным для установки.
