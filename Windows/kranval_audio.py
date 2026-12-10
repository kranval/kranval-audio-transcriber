from __future__ import annotations

import os
import shutil
import sys
import tempfile
from pathlib import Path

from PySide6.QtCore import QProcess, QProcessEnvironment, Qt, QTimer
from PySide6.QtGui import QIcon
from PySide6.QtWidgets import (
    QApplication, QComboBox, QFileDialog, QFrame, QHBoxLayout, QLabel,
    QMainWindow, QMessageBox, QPushButton, QProgressBar, QTextEdit,
    QVBoxLayout, QWidget,
)

APP_NAME = "kranval audio"
MODELS = [
    ("Whisper Medium", "whisper-medium", "Баланс скорости и качества · около 1,5 ГБ"),
    ("Whisper Large-v3 Turbo", "whisper-turbo", "Быстрее Large-v3 · около 1,6 ГБ"),
    ("Whisper Large-v3", "whisper-large", "Максимальная точность · около 3 ГБ"),
    ("Whisper Base", "whisper-base", "Компактная модель · около 150 МБ"),
]
LANGUAGES = [("Автоопределение", "auto"), ("Русский", "Russian"), ("Английский", "English")]


def project_root() -> Path:
    return Path(__file__).resolve().parents[1]


ROOT = project_root()
BACKEND = ROOT / "Backend" / "backend.py"
MODEL_MANAGER = ROOT / "Backend" / "model_manager.py"
FFMPEG = ROOT / "ffmpeg.exe"
WORKER_PYTHON = ROOT / "python" / "python.exe"
if not WORKER_PYTHON.is_file():
    WORKER_PYTHON = Path(sys.executable)


class MainWindow(QMainWindow):
    def __init__(self) -> None:
        super().__init__()
        self.setWindowTitle(APP_NAME)
        self.resize(960, 740)
        self.setMinimumSize(820, 640)
        self.setAcceptDrops(True)

        icon = ROOT / "Resources" / "kranval-icon.png"
        if icon.is_file():
            self.setWindowIcon(QIcon(str(icon)))

        self.source: Path | None = None
        self.output: Path | None = None
        self.temp_dir: Path | None = None
        self.process: QProcess | None = None
        self.process_kind: str | None = None
        self.output_buffer = ""
        self.cancel_requested = False
        self.model_ready: dict[str, bool] = {}

        self._build_ui()
        self._refresh_models()

    def _build_ui(self) -> None:
        central = QWidget()
        self.setCentralWidget(central)
        page = QVBoxLayout(central)
        page.setContentsMargins(22, 18, 22, 16)
        page.setSpacing(13)

        header = QHBoxLayout()
        brand = QVBoxLayout()
        title = QLabel(APP_NAME)
        title.setObjectName("appTitle")
        subtitle = QLabel("Локальная расшифровка аудио и видео")
        subtitle.setObjectName("muted")
        brand.addWidget(title)
        brand.addWidget(subtitle)
        header.addLayout(brand)
        header.addStretch()
        local_badge = QLabel("●  Файлы остаются на компьютере")
        local_badge.setObjectName("localBadge")
        header.addWidget(local_badge)
        page.addLayout(header)

        self.drop_frame = QFrame()
        self.drop_frame.setObjectName("dropFrame")
        self.drop_frame.setAcceptDrops(True)
        drop_layout = QVBoxLayout(self.drop_frame)
        drop_layout.setContentsMargins(16, 16, 16, 16)
        self.file_label = QLabel("Перетащи аудио- или видеофайл сюда")
        self.file_label.setObjectName("dropTitle")
        self.file_label.setAlignment(Qt.AlignCenter)
        hint = QLabel("MP3 · WAV · M4A · MP4 · MOV · FLAC · OGG · OPUS · MKV · WEBM")
        hint.setObjectName("muted")
        hint.setAlignment(Qt.AlignCenter)
        self.choose_button = QPushButton("Выбрать файл")
        self.choose_button.clicked.connect(self._choose_file)
        drop_layout.addWidget(self.file_label)
        drop_layout.addWidget(hint)
        drop_layout.addWidget(self.choose_button, alignment=Qt.AlignCenter)
        page.addWidget(self.drop_frame)

        controls = QHBoxLayout()
        model_column = QVBoxLayout()
        model_column.addWidget(QLabel("Модель распознавания"))
        self.model_combo = QComboBox()
        for label, code, _description in MODELS:
            self.model_combo.addItem(label, code)
        self.model_combo.currentIndexChanged.connect(self._update_controls)
        model_column.addWidget(self.model_combo)
        self.model_description = QLabel(MODELS[0][2])
        self.model_description.setObjectName("muted")
        model_column.addWidget(self.model_description)
        controls.addLayout(model_column, 3)

        language_column = QVBoxLayout()
        language_column.addWidget(QLabel("Язык"))
        self.language_combo = QComboBox()
        for label, code in LANGUAGES:
            self.language_combo.addItem(label, code)
        language_column.addWidget(self.language_combo)
        language_hint = QLabel("Автоматически определяет язык записи.")
        language_hint.setObjectName("muted")
        language_column.addWidget(language_hint)
        controls.addLayout(language_column, 2)
        page.addLayout(controls)

        actions = QHBoxLayout()
        self.download_button = QPushButton("Загрузить модель")
        self.download_button.clicked.connect(self._download_model)
        self.run_button = QPushButton("Распознать")
        self.run_button.setObjectName("primaryButton")
        self.run_button.clicked.connect(self._start_transcription)
        self.stop_button = QPushButton("Остановить")
        self.stop_button.setObjectName("dangerButton")
        self.stop_button.clicked.connect(self._cancel_process)
        self.open_button = QPushButton("Открыть TXT")
        self.open_button.clicked.connect(self._open_output)
        self.copy_button = QPushButton("Копировать")
        self.copy_button.clicked.connect(self._copy_text)
        actions.addWidget(self.download_button)
        actions.addWidget(self.run_button)
        actions.addWidget(self.stop_button)
        actions.addStretch()
        actions.addWidget(self.open_button)
        actions.addWidget(self.copy_button)
        page.addLayout(actions)

        progress_header = QHBoxLayout()
        self.status_label = QLabel("Проверяю наличие моделей…")
        self.status_label.setObjectName("status")
        self.progress_detail = QLabel("")
        self.progress_detail.setObjectName("muted")
        progress_header.addWidget(self.status_label, 1)
        progress_header.addWidget(self.progress_detail)
        page.addLayout(progress_header)
        self.progress_bar = QProgressBar()
        self.progress_bar.setRange(0, 100)
        self.progress_bar.setTextVisible(False)
        page.addWidget(self.progress_bar)

        result_header = QHBoxLayout()
        result_title = QLabel("Результат")
        result_title.setObjectName("sectionTitle")
        result_header.addWidget(result_title)
        result_header.addStretch()
        result_note = QLabel("Текст можно редактировать перед копированием.")
        result_note.setObjectName("muted")
        result_header.addWidget(result_note)
        page.addLayout(result_header)

        self.transcript = QTextEdit()
        self.transcript.setPlaceholderText("Здесь появится расшифровка записи…")
        self.transcript.setAcceptRichText(False)
        self.transcript.textChanged.connect(self._update_controls)
        page.addWidget(self.transcript, 1)

        footer = QLabel("kranval audio  ·  Windows  ·  локальная обработка")
        footer.setObjectName("muted")
        page.addWidget(footer, alignment=Qt.AlignRight)

        self.setStyleSheet("""
            QMainWindow,QWidget { background:#f7f8fa; color:#20232a; font-family:"Segoe UI"; font-size:10pt; }
            QLabel#appTitle { font-size:23pt; font-weight:650; color:#141820; }
            QLabel#muted { color:#687383; font-size:9pt; }
            QLabel#localBadge { color:#35735a; font-size:9pt; }
            QLabel#dropTitle { font-size:13pt; font-weight:600; padding:7px; }
            QLabel#sectionTitle { font-size:12pt; font-weight:650; }
            QLabel#status { font-weight:600; color:#303b4a; }
            QFrame#dropFrame { background:white; border:1px dashed #9aa8bc; border-radius:12px; }
            QComboBox,QTextEdit { background:white; border:1px solid #cbd2dc; border-radius:7px; padding:8px; }
            QPushButton { border:0; border-radius:7px; padding:9px 13px; min-height:20px; font-weight:600; background:#e9edf4; color:#263345; }
            QPushButton:hover { background:#dde4ee; }
            QPushButton:disabled { color:#9aa1aa; background:#e4e7ec; }
            QPushButton#primaryButton { background:#2563eb; color:white; }
            QPushButton#primaryButton:hover { background:#1d4ed8; }
            QPushButton#dangerButton { background:#fee2e2; color:#991b1b; }
            QProgressBar { border:0; background:#e5e9ef; border-radius:5px; max-height:10px; }
            QProgressBar::chunk { background:#3974e8; border-radius:5px; }
        """)
        self._update_controls()

    def dragEnterEvent(self, event) -> None:
        if event.mimeData().hasUrls():
            event.acceptProposedAction()

    def dropEvent(self, event) -> None:
        urls = event.mimeData().urls()
        if urls:
            candidate = Path(urls[0].toLocalFile())
            if candidate.is_file():
                self._set_file(candidate)
                event.acceptProposedAction()

    def _choose_file(self) -> None:
        filename, _ = QFileDialog.getOpenFileName(
            self,
            "Выбрать аудио- или видеофайл",
            "",
            "Медиафайлы (*.mp3 *.wav *.m4a *.mp4 *.mov *.flac *.ogg *.opus *.mkv *.webm *.avi *.aac *.wma);;Все файлы (*.*)",
        )
        if filename:
            self._set_file(Path(filename))

    def _set_file(self, path: Path) -> None:
        self.source = path
        self.output = path.with_suffix(".txt")
        self.file_label.setText(path.name)
        self.file_label.setToolTip(str(path))
        self.transcript.clear()
        self.progress_bar.setValue(0)
        self.status_label.setText("Файл готов к распознаванию")
        self._update_controls()

    def _selected_model(self) -> str:
        return str(self.model_combo.currentData())

    def _runtime_ok(self) -> bool:
        missing = [str(path) for path in (BACKEND, MODEL_MANAGER) if not path.is_file()]
        if missing:
            QMessageBox.critical(self, APP_NAME, "Не найдены компоненты программы:\n" + "\n".join(missing))
            return False
        if not WORKER_PYTHON.is_file():
            QMessageBox.critical(self, APP_NAME, "Не найден встроенный Python runtime.")
            return False
        return True

    def _refresh_models(self) -> None:
        if MODEL_MANAGER.is_file():
            self._start_process("status", [str(MODEL_MANAGER), "status-all"])

    def _download_model(self) -> None:
        if not self._runtime_ok():
            return
        self.progress_bar.setValue(0)
        self.progress_detail.clear()
        self._start_process("download", [str(MODEL_MANAGER), "download", self._selected_model()])

    def _start_transcription(self) -> None:
        if not self._runtime_ok():
            return
        if not self.source or not self.source.is_file():
            QMessageBox.information(self, APP_NAME, "Сначала выбери аудио- или видеофайл.")
            return
        if not self.model_ready.get(self._selected_model(), False):
            QMessageBox.information(self, APP_NAME, "Сначала загрузи выбранную модель.")
            return
        if not FFMPEG.is_file():
            QMessageBox.critical(self, APP_NAME, "В сборке не найден ffmpeg.exe.")
            return

        self.cancel_requested = False
        self.progress_bar.setValue(0)
        self.progress_detail.setText("Подготовка аудио…")
        self.temp_dir = Path(tempfile.mkdtemp(prefix="kranval-audio-"))
        wav_path = self.temp_dir / "audio.wav"
        self.output = self.source.with_suffix(".txt")
        arguments = [
            "-hide_banner", "-nostdin", "-y", "-i", str(self.source),
            "-map", "0:a:0", "-vn", "-ac", "1", "-ar", "16000",
            "-c:a", "pcm_s16le", "-f", "wav", "-progress", "pipe:1", "-nostats",
            str(wav_path),
        ]
        self._start_process("ffmpeg", arguments, str(FFMPEG))

    def _start_backend(self) -> None:
        assert self.temp_dir and self.output
        arguments = [
            str(BACKEND), str(self.temp_dir / "audio.wav"),
            self._selected_model(), str(self.language_combo.currentData()),
            str(self.output),
        ]
        self._start_process("backend", arguments)

    def _start_process(self, kind: str, arguments: list[str], executable: str | None = None) -> None:
        if self.process is not None:
            return
        self.process_kind = kind
        self.output_buffer = ""
        self.cancel_requested = False
        process = QProcess(self)
        process.setProcessChannelMode(QProcess.MergedChannels)
        environment = QProcessEnvironment.systemEnvironment()
        environment.insert("PYTHONNOUSERSITE", "1")
        environment.insert("PYTHONUTF8", "1")
        environment.insert("PYTHONUNBUFFERED", "1")
        environment.insert("PYTHONDONTWRITEBYTECODE", "1")
        environment.insert("HF_HUB_DISABLE_PROGRESS_BARS", "0")
        environment.insert("PATH", str(ROOT) + os.pathsep + environment.value("PATH"))

        if kind == "backend":
            try:
                import torch
                device = "cuda" if torch.cuda.is_available() else "cpu"
            except Exception:
                device = "cpu"
            environment.insert("KRANVAL_WHISPER_DEVICE", device)

        process.setProcessEnvironment(environment)
        process.readyReadStandardOutput.connect(self._read_process_output)
        process.finished.connect(self._process_finished)
        process.errorOccurred.connect(self._process_error)
        self.process = process
        process.start(executable or str(WORKER_PYTHON), arguments)

        if not process.waitForStarted(7000):
            QMessageBox.critical(self, APP_NAME, process.errorString())
            self._cleanup_process()
        self._update_controls()

    def _read_process_output(self) -> None:
        if not self.process:
            return
        chunk = bytes(self.process.readAllStandardOutput()).decode("utf-8", errors="replace")
        self.output_buffer += chunk.replace("\r", "\n")
        lines = self.output_buffer.split("\n")
        self.output_buffer = lines.pop() if lines else ""
        for line in lines:
            self._handle_output_line(line.strip())

    def _handle_output_line(self, line: str) -> None:
        if not line:
            return
        if line.startswith("STATUS:"):
            self.status_label.setText(line[7:])
        elif line.startswith("ERROR:"):
            self.status_label.setText("Ошибка")
            QMessageBox.warning(self, APP_NAME, line[6:])
        elif line.startswith("DOWNLOAD_PROGRESS:"):
            fields = line.split(":", 2)
            if len(fields) == 3:
                try:
                    fraction = max(0.0, min(1.0, float(fields[1])))
                    self.progress_bar.setValue(round(fraction * 100))
                except ValueError:
                    pass
                self.progress_detail.setText(fields[2])
        elif line.startswith("MODEL_STATUS:"):
            fields = line.split(":")
            if len(fields) >= 4 and fields[1] in {item[1] for item in MODELS}:
                self.model_ready[fields[1]] = fields[2] == "1"
        elif line.startswith("PROGRESS:"):
            try:
                fraction = max(0.0, min(1.0, float(line[9:])))
                self.progress_bar.setValue(round(fraction * 100))
            except ValueError:
                pass
        elif line.startswith("OUTPUT:"):
            self.output = Path(line[7:])
        elif line.startswith("RESULT:"):
            self.transcript.setPlainText(line[7:])
        elif self.process_kind == "backend" and "%" in line[:5]:
            try:
                percent = int(line.split("%", 1)[0].strip())
                self.progress_bar.setValue(max(0, min(100, percent)))
            except ValueError:
                pass
        elif self.process_kind == "ffmpeg" and line.startswith("out_time_ms="):
            try:
                elapsed = int(line.split("=", 1)[1])
                self.progress_bar.setValue(max(1, min(11, elapsed // 1_000_000)))
            except ValueError:
                pass

    def _process_finished(self, exit_code: int, _exit_status) -> None:
        self._read_process_output()
        kind = self.process_kind
        was_cancelled = self.cancel_requested

        if kind == "ffmpeg":
            if was_cancelled:
                self.status_label.setText("Подготовка аудио отменена")
                self._cleanup_temp()
            elif exit_code == 0:
                self.progress_bar.setValue(12)
                self._start_backend()
                return
            else:
                self.status_label.setText("Не удалось подготовить аудио")
                QMessageBox.critical(
                    self, APP_NAME,
                    "FFmpeg не смог обработать файл. Проверь, что в записи есть аудиодорожка.",
                )
                self._cleanup_temp()
        elif kind == "backend":
            if was_cancelled:
                self.status_label.setText("Распознавание остановлено")
            elif exit_code == 0:
                self.progress_bar.setValue(100)
                self.status_label.setText("Готово. Текст сохранён рядом с исходным файлом.")
            else:
                self.status_label.setText("Распознавание завершилось с ошибкой")
            self._cleanup_temp()
        elif kind == "download":
            if was_cancelled:
                self.status_label.setText("Загрузка отменена")
            elif exit_code == 0:
                self.model_ready[self._selected_model()] = True
                self.progress_bar.setValue(100)
                self.status_label.setText("Модель успешно загружена")
            else:
                self.status_label.setText("Не удалось загрузить модель")
        elif kind == "status":
            self.status_label.setText("Проверка моделей завершена")

        self._cleanup_process()

    def _process_error(self, _error) -> None:
        if self.process and self.process.state() == QProcess.NotRunning:
            self.status_label.setText("Ошибка запуска: " + self.process.errorString())
            self._cleanup_process()

    def _cancel_process(self) -> None:
        if not self.process:
            return
        self.cancel_requested = True
        self.status_label.setText("Останавливаю…")
        self.stop_button.setEnabled(False)
        process = self.process
        process.terminate()
        QTimer.singleShot(
            3000,
            lambda: process.kill() if process.state() != QProcess.NotRunning else None,
        )

    def _cleanup_process(self) -> None:
        if self.process:
            self.process.deleteLater()
        self.process = None
        self.process_kind = None
        self.cancel_requested = False
        self._update_controls()

    def _cleanup_temp(self) -> None:
        if self.temp_dir:
            shutil.rmtree(self.temp_dir, ignore_errors=True)
        self.temp_dir = None

    def _update_controls(self, *_args) -> None:
        if not hasattr(self, "model_combo"):
            return
        busy = self.process is not None
        selected = self._selected_model()
        index = self.model_combo.currentIndex()
        self.model_description.setText(MODELS[index][2])
        self.choose_button.setEnabled(not busy)
        self.model_combo.setEnabled(not busy)
        self.language_combo.setEnabled(not busy)
        self.download_button.setEnabled(not busy and not self.model_ready.get(selected, False))
        self.run_button.setEnabled(
            not busy and self.source is not None and self.model_ready.get(selected, False)
        )
        self.stop_button.setEnabled(busy)
        self.open_button.setEnabled(bool(self.output and self.output.is_file()))
        self.copy_button.setEnabled(bool(self.transcript.toPlainText().strip()))

    def _open_output(self) -> None:
        if self.output and self.output.is_file():
            os.startfile(str(self.output))

    def _copy_text(self) -> None:
        QApplication.clipboard().setText(self.transcript.toPlainText())

    def closeEvent(self, event) -> None:
        if self.process:
            self.process.terminate()
            self.process.waitForFinished(2500)
        self._cleanup_temp()
        event.accept()


def main() -> int:
    app = QApplication(sys.argv)
    app.setApplicationName(APP_NAME)
    window = MainWindow()
    window.show()
    return app.exec()


if __name__ == "__main__":
    raise SystemExit(main())
