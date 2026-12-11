# kranval audio 1.3.0 — Windows test candidate

## Что нового

- Встроенный CPython 3.12.16.
- Faster-Whisper 1.2.1 и CTranslate2 4.4.0.
- PyAV удалён из Windows runtime. Медиа декодируется отдельным FFmpeg 9.1 процессом в mono 16 kHz float32 PCM.
- Сокращённый Qt runtime: QtCore, QtGui, QtWidgets и Windows platform plugin.
- Модели Whisper скачиваются отдельно.
- CUDA/cuDNN не включены в базовый Setup; NVIDIA runtime загружается отдельно после согласия с условиями NVIDIA.

## Проверки на сборочной машине

| Проверка | Результат |
|---|---|
| Unit/regression tests | 27/27 PASS |
| Python compilation и PowerShell parser | PASS |
| Декодирование десяти типов медиа | PASS |
| Embedded runtime и PySide6 MainWindow smoke | PASS |
| Запуск установленного launcher и видимого окна | PASS |
| Реальное CPU-распознавание тестовой речи | PASS |
| Тихая установка Inno Setup | PASS |
| Полное удаление приложения | PASS; кэш моделей и пользовательские данные сохранены |
| Обнаружение GTX 1650 через CTranslate2 | PASS |
| Реальное CUDA-распознавание | NOT TESTED |

Обнаружение GPU не равно успешному GPU inference. Для окончательной проверки NVIDIA нужно подключить CUDA/cuDNN и выполнить реальное распознавание.

## Размер

- Setup EXE: 142 781 201 bytes (около 136.1 MiB).
- Чистая установка: около 461 MiB.
- Встроенный Python: 3.12.16.
- Модель Base скачивается отдельно.

Установщик не подписан сертификатом издателя; Windows SmartScreen может показать предупреждение. Перед запуском проверяйте SHA-256 по файлу SHA256SUMS.txt.

## Ограничения перед публичным выпуском

1. Проверить CUDA-транскрибацию на отдельных NVIDIA-компьютерах.
2. Завершить индивидуальную проверку лицензий всех внешних библиотек, включённых в FFmpeg DLL.

До закрытия этих пунктов сборка остаётся тестовым кандидатом.