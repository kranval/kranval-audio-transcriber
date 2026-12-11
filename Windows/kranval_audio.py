from __future__ import annotations

import os
import re
from functools import lru_cache
import sys
import subprocess
import shutil
import time
from pathlib import Path

from PySide6.QtCore import QProcess, QProcessEnvironment, Qt, QTimer
from PySide6.QtGui import QIcon
from PySide6.QtWidgets import (
    QApplication,
    QComboBox,
    QFileDialog,
    QFrame,
    QHBoxLayout,
    QLabel,
    QMainWindow,
    QMessageBox,
    QPushButton,
    QProgressBar,
    QSizePolicy,
    QTextEdit,
    QVBoxLayout,
    QWidget,
)

APP_NAME = "kranval audio"
MODELS = [
    (
        "Whisper Small — рекомендована",
        "whisper-small",
        "Рекомендуем для большинства записей · около 2 ГБ VRAM · 460 МБ на диске",
    ),
    (
        "Whisper Base — быстрее",
        "whisper-base",
        "Самая компактная · около 1 ГБ VRAM · 140 МБ на диске · ниже точность",
    ),
    (
        "Whisper Medium — точнее",
        "whisper-medium",
        "Выше точность · около 5 ГБ VRAM · на видеокарте 4 ГБ запускается на CPU",
    ),
    (
        "Whisper Large-v3 Turbo",
        "whisper-turbo",
        "Быстрая на мощной видеокарте · около 6 ГБ VRAM",
    ),
    (
        "Whisper Large-v3 — максимальная точность",
        "whisper-large",
        "Тяжёлая модель · около 10 ГБ VRAM · для мощных GPU",
    ),
]
LANGUAGES = [
    ("Автоопределение", "auto"),
    ("Русский", "Russian"),
    ("Английский", "English"),
]
MODEL_VRAM_GIB = {
    "whisper-base": 1.35,
    "whisper-small": 2.45,
    "whisper-medium": 5.5,
    "whisper-turbo": 6.5,
    "whisper-large": 10.5,
}


def project_root() -> Path:
    return Path(__file__).resolve().parents[1]


def parse_hms(value: str) -> int | None:
    parts = value.strip().split(":")
    if not parts or not all(part.isdigit() for part in parts):
        return None
    try:
        if len(parts) == 2:
            minutes, seconds = (int(part) for part in parts)
            if seconds >= 60:
                return None
            return minutes * 60 + seconds
        if len(parts) == 3:
            hours, minutes, seconds = (int(part) for part in parts)
            if minutes >= 60 or seconds >= 60:
                return None
            return hours * 3600 + minutes * 60 + seconds
    except ValueError:
        return None
    return None


def format_duration(seconds: int) -> str:
    seconds = max(0, int(seconds))
    hours, remainder = divmod(seconds, 3600)
    minutes, seconds = divmod(remainder, 60)
    if hours:
        return f"{hours:02d}:{minutes:02d}:{seconds:02d}"
    return f"{minutes:02d}:{seconds:02d}"


ROOT = project_root()
BACKEND = ROOT / "Windows" / "backend.py"
MODEL_MANAGER = ROOT / "Windows" / "model_manager.py"
CUDA_RUNTIME_BIN = ROOT / "runtime" / "cuda12" / "bin"
CUDA_DRIVER_MINIMUM = (528, 33)
WORKER_PYTHON = ROOT / "python" / "python.exe"
if not WORKER_PYTHON.is_file():
    WORKER_PYTHON = Path(sys.executable)


class MainWindow(QMainWindow):
    def __init__(self) -> None:
        super().__init__()
        self.setWindowTitle(APP_NAME)
        self.resize(1060, 780)
        self.setMinimumSize(860, 650)
        self.setAcceptDrops(True)

        icon = ROOT / "Resources" / "kranval-icon.png"
        if icon.is_file():
            self.setWindowIcon(QIcon(str(icon)))

        self.source: Path | None = None
        self.output: Path | None = None
        self.process: QProcess | None = None
        self.process_kind: str | None = None
        self.output_buffer = ""
        self.cancel_requested = False
        self.model_ready: dict[str, bool] = {}
        self.eta_seconds: int | None = None
        self.eta_started_at: float | None = None
        self.eta_timer = QTimer(self)
        self.eta_timer.setInterval(1000)
        self.eta_timer.timeout.connect(self._tick_eta)

        self._build_ui()
        self._refresh_models()

    def _build_ui(self) -> None:
        central = QWidget()
        self.setCentralWidget(central)
        page = QVBoxLayout(central)
        page.setContentsMargins(18, 14, 18, 12)
        page.setSpacing(10)

        header = QHBoxLayout()
        brand = QVBoxLayout()
        brand.setSpacing(2)
        title = QLabel(APP_NAME)
        title.setObjectName("appTitle")
        subtitle = QLabel("Локальная расшифровка аудио и видео")
        subtitle.setObjectName("muted")
        brand.addWidget(title)
        brand.addWidget(subtitle)
        header.addLayout(brand)
        header.addStretch()

        self.accelerator_label = QLabel("Ускорение: автоматический выбор")
        self.accelerator_label.setObjectName("deviceBadge")
        header.addWidget(self.accelerator_label)

        local_badge = QLabel("●  Файлы остаются на компьютере")
        local_badge.setObjectName("localBadge")
        header.addWidget(local_badge)
        page.addLayout(header)

        # Compact one-row drop zone: it replaces the previous tall upload panel.
        self.drop_frame = QFrame()
        self.drop_frame.setObjectName("dropFrame")
        self.drop_frame.setAcceptDrops(False)
        self.drop_frame.setMinimumHeight(66)
        self.drop_frame.setMaximumHeight(76)
        drop_layout = QHBoxLayout(self.drop_frame)
        drop_layout.setContentsMargins(14, 8, 14, 8)
        drop_layout.setSpacing(12)

        self.file_icon = QLabel("↓")
        self.file_icon.setObjectName("fileIcon")
        self.file_icon.setAlignment(Qt.AlignCenter)
        self.file_icon.setFixedWidth(30)

        file_info = QVBoxLayout()
        file_info.setSpacing(2)
        self.file_label = QLabel("Перетащи аудио- или видеофайл сюда")
        self.file_label.setObjectName("dropTitle")
        self.file_label.setAlignment(Qt.AlignLeft | Qt.AlignVCenter)
        self.file_label.setTextInteractionFlags(Qt.TextSelectableByMouse)
        self.file_hint = QLabel("MP3 · WAV · M4A · MP4 · MOV · FLAC · OGG · OPUS · MKV · WEBM")
        self.file_hint.setObjectName("muted")
        file_info.addWidget(self.file_label)
        file_info.addWidget(self.file_hint)

        self.choose_button = QPushButton("Выбрать файл…")
        self.choose_button.setObjectName("secondaryButton")
        self.choose_button.clicked.connect(self._choose_file)

        drop_layout.addWidget(self.file_icon)
        drop_layout.addLayout(file_info, 1)
        drop_layout.addWidget(self.choose_button)
        page.addWidget(self.drop_frame)

        controls = QHBoxLayout()
        controls.setSpacing(16)

        model_column = QVBoxLayout()
        model_column.setSpacing(5)
        model_column.addWidget(QLabel("Модель распознавания"))
        self.model_combo = QComboBox()
        for label, code, _description in MODELS:
            self.model_combo.addItem(label, code)
        self.model_combo.setCurrentIndex(0)
        self.model_combo.currentIndexChanged.connect(self._update_controls)
        model_column.addWidget(self.model_combo)

        model_meta = QHBoxLayout()
        self.model_description = QLabel(MODELS[0][2])
        self.model_description.setObjectName("muted")
        self.model_description.setWordWrap(True)
        model_meta.addWidget(self.model_description, 1)
        self.model_state_label = QLabel("Проверяю модели…")
        self.model_state_label.setObjectName("modelState")
        model_meta.addWidget(self.model_state_label)
        model_column.addLayout(model_meta)
        controls.addLayout(model_column, 3)

        language_column = QVBoxLayout()
        language_column.setSpacing(5)
        language_column.addWidget(QLabel("Язык"))
        self.language_combo = QComboBox()
        for label, code in LANGUAGES:
            self.language_combo.addItem(label, code)
        language_column.addWidget(self.language_combo)
        language_hint = QLabel("Автоматически определяет язык записи.")
        language_hint.setObjectName("muted")
        language_column.addWidget(language_hint)
        controls.addLayout(language_column, 1)
        page.addLayout(controls)

        actions = QHBoxLayout()
        actions.setSpacing(9)
        self.download_button = QPushButton("Загрузить Small")
        self.download_button.setObjectName("secondaryButton")
        self.download_button.clicked.connect(self._download_model)
        self.run_button = QPushButton("Распознать")
        self.run_button.setObjectName("primaryButton")
        self.run_button.clicked.connect(self._start_transcription)
        self.gpu_button = QPushButton("Подключить NVIDIA")
        self.gpu_button.setObjectName("secondaryButton")
        self.gpu_button.clicked.connect(self._install_gpu_runtime)
        self.stop_button = QPushButton("Остановить")
        self.stop_button.setObjectName("dangerButton")
        self.stop_button.clicked.connect(self._cancel_process)
        self.open_button = QPushButton("Открыть TXT")
        self.open_button.setObjectName("secondaryButton")
        self.open_button.clicked.connect(self._open_output)
        self.copy_button = QPushButton("Копировать")
        self.copy_button.setObjectName("secondaryButton")
        self.copy_button.clicked.connect(self._copy_text)

        actions.addWidget(self.download_button)
        actions.addWidget(self.run_button)
        actions.addWidget(self.gpu_button)
        actions.addWidget(self.stop_button)
        actions.addStretch()
        actions.addWidget(self.open_button)
        actions.addWidget(self.copy_button)
        page.addLayout(actions)

        progress_header = QHBoxLayout()
        self.status_label = QLabel("Проверяю наличие моделей…")
        self.status_label.setObjectName("status")
        self.status_label.setMinimumWidth(0)
        self.status_label.setSizePolicy(QSizePolicy.Expanding, QSizePolicy.Preferred)
        self.progress_detail = QLabel("")
        self.progress_detail.setObjectName("progressDetail")
        self.progress_detail.setAlignment(Qt.AlignRight | Qt.AlignVCenter)
        progress_header.addWidget(self.status_label, 1)
        progress_header.addWidget(self.progress_detail)
        page.addLayout(progress_header)

        self.progress_bar = QProgressBar()
        self.progress_bar.setRange(0, 100)
        self.progress_bar.setTextVisible(False)
        self.progress_bar.setFixedHeight(9)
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
        self.transcript.setLineWrapMode(QTextEdit.WidgetWidth)
        self.transcript.setSizePolicy(QSizePolicy.Expanding, QSizePolicy.Expanding)
        self.transcript.setMinimumHeight(300)
        self.transcript.textChanged.connect(self._update_controls)
        page.addWidget(self.transcript, 1)

        footer = QLabel("kranval audio  ·  Windows  ·  локальная обработка")
        footer.setObjectName("muted")
        page.addWidget(footer, alignment=Qt.AlignRight)

        self.setStyleSheet("""
            QMainWindow,QWidget {
                background:#f7f8fa;
                color:#20232a;
                font-family:"Segoe UI";
                font-size:10pt;
            }
            QLabel#appTitle {
                font-size:22pt;
                font-weight:650;
                color:#141820;
            }
            QLabel#muted {
                color:#687383;
                font-size:9pt;
            }
            QLabel#localBadge {
                color:#35735a;
                font-size:9pt;
                padding-left:8px;
            }
            QLabel#deviceBadge {
                color:#334e73;
                background:#e9eff8;
                border-radius:7px;
                padding:6px 9px;
                font-size:9pt;
            }
            QLabel#dropTitle {
                font-size:11pt;
                font-weight:600;
                color:#202a38;
            }
            QLabel#fileIcon {
                color:#3974e8;
                font-size:24pt;
                font-weight:500;
            }
            QLabel#sectionTitle {
                font-size:12pt;
                font-weight:650;
            }
            QLabel#status {
                font-weight:600;
                color:#303b4a;
            }
            QLabel#progressDetail {
                color:#52637b;
                font-size:9pt;
            }
            QLabel#modelState {
                color:#35735a;
                font-size:9pt;
            }
            QFrame#dropFrame {
                background:white;
                border:1px dashed #9aa8bc;
                border-radius:10px;
            }
            QComboBox,QTextEdit {
                background:white;
                border:1px solid #cbd2dc;
                border-radius:7px;
                padding:7px;
            }
            QPushButton {
                border:0;
                border-radius:7px;
                padding:8px 12px;
                min-height:20px;
                font-weight:600;
                background:#e9edf4;
                color:#263345;
            }
            QPushButton:hover { background:#dde4ee; }
            QPushButton:disabled {
                color:#9aa1aa;
                background:#e4e7ec;
            }
            QPushButton#primaryButton {
                background:#2563eb;
                color:white;
            }
            QPushButton#primaryButton:hover { background:#1d4ed8; }
            QPushButton#dangerButton {
                background:#fee2e2;
                color:#991b1b;
            }
            QProgressBar {
                border:0;
                background:#e5e9ef;
                border-radius:4px;
            }
            QProgressBar::chunk {
                background:#3974e8;
                border-radius:4px;
            }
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
        self.progress_bar.setRange(0, 100)
        self.progress_bar.setValue(0)
        self.progress_detail.clear()
        self._reset_eta()
        self.status_label.setText("Файл готов к распознаванию")
        self._update_controls()

    def _selected_model(self) -> str:
        return str(self.model_combo.currentData())

    def _runtime_ok(self) -> bool:
        missing = [str(path) for path in (BACKEND, MODEL_MANAGER) if not path.is_file()]
        if missing:
            QMessageBox.critical(
                self,
                APP_NAME,
                "Не найдены компоненты программы:\n" + "\n".join(missing),
            )
            return False
        if not WORKER_PYTHON.is_file():
            QMessageBox.critical(self, APP_NAME, "Не найден встроенный Python runtime.")
            return False
        return True

    def _refresh_models(self) -> None:
        if MODEL_MANAGER.is_file():
            self.model_state_label.setText("Проверяю кеш…")
            self._start_process("status", [str(MODEL_MANAGER), "status-all"])

    def _download_model(self) -> None:
        if not self._runtime_ok():
            return
        self.progress_bar.setRange(0, 100)
        self.progress_bar.setValue(0)
        self.progress_detail.clear()
        self._reset_eta()
        self.status_label.setText("Подготавливаю загрузку модели…")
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

        self.output = self.source.with_suffix(".txt")
        self.progress_bar.setRange(0, 100)
        self.progress_bar.setValue(0)
        self.progress_detail.setText("Открываю медиафайл…")
        self._reset_eta()
        self._start_backend()

    def _start_backend(self) -> None:
        assert self.source and self.output
        self.progress_bar.setRange(0, 100)
        self.progress_bar.setValue(0)
        self.status_label.setText("Загружаю модель и подготавливаю распознавание…")
        self.progress_detail.setText("Оценка времени появится после начала распознавания")
        self._reset_eta()
        self.eta_timer.start()
        arguments = [
            str(BACKEND),
            str(self.source),
            self._selected_model(),
            str(self.language_combo.currentData()),
            str(self.output),
        ]
        self._start_process("backend", arguments)

    @staticmethod
    @lru_cache(maxsize=1)
    def _nvidia_driver() -> tuple[str, tuple[int, int]] | None:
        windows = Path(os.environ.get("WINDIR", r"C:\\Windows"))
        program_files = Path(os.environ.get("ProgramFiles", r"C:\\Program Files"))
        candidates = [
            shutil.which("nvidia-smi"),
            str(windows / "System32" / "nvidia-smi.exe"),
            str(program_files / "NVIDIA Corporation" / "NVSMI" / "nvidia-smi.exe"),
        ]
        for executable in dict.fromkeys(item for item in candidates if item):
            try:
                result = subprocess.run(
                    [
                        executable,
                        "--query-gpu=name,driver_version",
                        "--format=csv,noheader",
                    ],
                    capture_output=True,
                    text=True,
                    timeout=10,
                    check=True,
                )
                first = result.stdout.strip().splitlines()[0]
                name, version_text = [part.strip() for part in first.split(",", 1)]
                pieces = version_text.split(".")
                driver = (int(pieces[0]), int(pieces[1]) if len(pieces) > 1 else 0)
                return name, driver
            except (OSError, subprocess.SubprocessError, ValueError, IndexError):
                continue
        return None

    @staticmethod
    def _system_cuda_runtime() -> Path | None:
        required = (
            "cublas64_12.dll",
            "cublasLt64_12.dll",
            "cudnn_ops_infer64_8.dll",
            "cudnn_cnn_infer64_8.dll",
        )
        candidates = [
            Path(part.strip('"'))
            for part in os.environ.get("PATH", "").split(os.pathsep)
            if part
        ]
        toolkit_root = (
            Path(os.environ.get("ProgramFiles", r"C:\\Program Files"))
            / "NVIDIA GPU Computing Toolkit"
            / "CUDA"
        )
        if toolkit_root.is_dir():
            for version_dir in toolkit_root.glob("v12.*"):
                candidates.append(version_dir / "bin")

        for folder in candidates:
            if folder.is_dir() and all((folder / name).is_file() for name in required):
                return folder
        return None

    def _cuda_runtime_dir(self) -> Path | None:
        required = (
            "cublas64_12.dll",
            "cublasLt64_12.dll",
            "cudnn_ops_infer64_8.dll",
            "cudnn_cnn_infer64_8.dll",
        )
        if CUDA_RUNTIME_BIN.is_dir() and all(
            (CUDA_RUNTIME_BIN / name).is_file() for name in required
        ):
            return CUDA_RUNTIME_BIN
        return self._system_cuda_runtime()

    def _install_gpu_runtime(self) -> None:
        if not self._runtime_ok():
            return
        detected = self._nvidia_driver()
        if detected is None:
            QMessageBox.information(
                self,
                APP_NAME,
                "NVIDIA GPU или nvidia-smi не обнаружены. Программа продолжит работать на CPU.",
            )
            return
        _gpu_name, driver = detected
        if driver < CUDA_DRIVER_MINIMUM:
            QMessageBox.warning(
                self,
                APP_NAME,
                "Для CUDA 12 требуется драйвер NVIDIA 528.33 или новее. "
                f"Сейчас установлен {driver[0]}.{driver[1]}. Обнови драйвер и повтори установку.",
            )
            return
        if self._cuda_runtime_dir() is not None:
            QMessageBox.information(
                self,
                APP_NAME,
                "Совместимые CUDA/cuDNN DLL уже доступны. При распознавании приложение проверит GPU.",
            )
            return

        license_box = QMessageBox(self)
        license_box.setWindowTitle(APP_NAME)
        license_box.setIcon(QMessageBox.Icon.Information)
        license_box.setTextFormat(Qt.TextFormat.RichText)
        license_box.setText(
            "Для подключения NVIDIA приложение загрузит официальные библиотеки "
            "cuBLAS и cuDNN из пакетов NVIDIA на PyPI (около 1,1 ГБ). "
            "Библиотеки не входят в базовый установщик. Перед загрузкой ознакомься "
            "с условиями NVIDIA:<br><br>"
            '<a href="https://docs.nvidia.com/cuda/eula/">CUDA EULA</a><br>'
            '<a href="https://docs.nvidia.com/deeplearning/cudnn/latest/reference/eula.html">cuDNN EULA</a><br><br>'
            "Продолжая, ты подтверждаешь согласие с применимыми условиями NVIDIA."
        )
        license_box.setTextInteractionFlags(Qt.TextInteractionFlag.TextBrowserInteraction)
        license_box.setStandardButtons(
            QMessageBox.StandardButton.Yes | QMessageBox.StandardButton.No
        )
        license_box.setDefaultButton(QMessageBox.StandardButton.No)
        if license_box.exec() != QMessageBox.StandardButton.Yes:
            return

        script = ROOT / "Windows" / "gpu_runtime.py"
        if not script.is_file():
            QMessageBox.critical(self, APP_NAME, "Не найден установщик NVIDIA-компонента.")
            return
        self.progress_bar.setRange(0, 100)
        self.progress_bar.setValue(0)
        self.status_label.setText("Загружаю официальные NVIDIA-компоненты…")
        self._start_process(
            "gpu_install",
            [str(script), "install", "--nvidia-eula-accepted"],
        )

    def _select_inference_device(self, environment: QProcessEnvironment) -> None:
        detected = self._nvidia_driver()
        if detected is None:
            environment.insert("KRANVAL_WHISPER_DEVICE", "cpu")
            self.accelerator_label.setText("Ускорение: CPU")
            return

        gpu_name, driver = detected
        if driver < CUDA_DRIVER_MINIMUM:
            environment.insert("KRANVAL_WHISPER_DEVICE", "cpu")
            self.accelerator_label.setText(
                f"CPU · требуется обновить драйвер NVIDIA ({driver[0]}.{driver[1]})"
            )
            return

        runtime_dir = self._cuda_runtime_dir()
        if runtime_dir is None:
            environment.insert("KRANVAL_WHISPER_DEVICE", "cpu")
            self.accelerator_label.setText("CPU · NVIDIA-компонент не установлен")
            return

        environment.insert("PATH", str(runtime_dir) + os.pathsep + environment.value("PATH"))
        environment.insert("KRANVAL_CUDA_RUNTIME", str(runtime_dir))
        environment.insert("KRANVAL_WHISPER_DEVICE", "cuda")
        environment.insert("KRANVAL_GPU_NAME", gpu_name)
        self.accelerator_label.setText(f"GPU: {gpu_name} · CUDA 12")

    def _start_process(
        self,
        kind: str,
        arguments: list[str],
        executable: str | None = None,
    ) -> None:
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
            ffmpeg_exe = ROOT / "runtime" / "ffmpeg" / "bin" / "ffmpeg.exe"
            if ffmpeg_exe.is_file():
                environment.insert("KRANVAL_FFMPEG_EXE", str(ffmpeg_exe))
            self.accelerator_label.setText("Ускорение: проверяю GPU…")
            self._select_inference_device(environment)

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
            value = line[7:]
            self.status_label.setText(value)
            if value.startswith("Распознаю запись"):
                self.progress_detail.setText("Считаю оставшееся время…")
            elif value.startswith("Загружаю"):
                self.progress_detail.setText("Загрузка модели…")
            elif value.startswith("Использую NVIDIA"):
                self.accelerator_label.setText(value.replace("Использую NVIDIA GPU:", "GPU:"))
            elif value.startswith("Использую CPU"):
                self.accelerator_label.setText(value.replace("Использую CPU", "Ускорение: CPU"))
            return

        if line.startswith("ERROR:"):
            self.status_label.setText("Ошибка")
            self.progress_detail.setText("Проверь сообщение об ошибке")
            QMessageBox.warning(self, APP_NAME, line[6:])
            return

        if line.startswith("DOWNLOAD_PROGRESS:"):
            fields = line.split(":", 2)
            if len(fields) == 3:
                try:
                    fraction = max(0.0, min(1.0, float(fields[1])))
                    self.progress_bar.setRange(0, 100)
                    self.progress_bar.setValue(round(fraction * 100))
                except ValueError:
                    pass
                self.progress_detail.setText(fields[2])
            return

        if line.startswith("MODEL_STATUS:"):
            fields = line.split(":")
            if len(fields) >= 4 and fields[1] in {item[1] for item in MODELS}:
                self.model_ready[fields[1]] = fields[2] == "1"
                if fields[1] == self._selected_model():
                    self.model_state_label.setText(
                        "Модель загружена" if fields[2] == "1" else "Нужно загрузить"
                    )
                    self.model_state_label.setStyleSheet(
                        "color:#35735a;" if fields[2] == "1" else "color:#687383;"
                    )
                self._update_controls()
            return

        if line.startswith("PROGRESS:"):
            try:
                fraction = max(0.0, min(1.0, float(line[9:])))
                if fraction >= 1.0:
                    self.progress_bar.setRange(0, 100)
                    self.progress_bar.setValue(100)
                    self._reset_eta()
                    self.progress_detail.setText("Завершение…")
                else:
                    self.progress_bar.setRange(0, 100)
                    self.progress_bar.setValue(round(12 + fraction * 88))
            except ValueError:
                pass
            return

        if line.startswith("OUTPUT:"):
            self.output = Path(line[7:])
            return

        if line.startswith("RESULT:"):
            self.transcript.setPlainText(line[7:])
            return

        if self.process_kind == "backend":
            self._parse_whisper_progress(line)

    def _parse_whisper_progress(self, line: str) -> None:
        match = re.match(r"^\s*(\d{1,3})%\|", line)
        if not match:
            return

        try:
            percent = max(0, min(100, int(match.group(1))))
        except ValueError:
            return

        self.progress_bar.setRange(0, 100)
        self.progress_bar.setValue(12 + round(percent * 0.88))

        eta_match = re.search(r"\[\s*[\d:]+\s*<\s*([\d:]+)\s*,", line)
        if eta_match:
            eta = parse_hms(eta_match.group(1))
            if eta is not None:
                self.eta_seconds = eta
                self.eta_started_at = time.monotonic()
                self._update_eta_label()
                self.eta_timer.start()
                return

        if percent >= 100:
            self._reset_eta()
            self.progress_detail.setText("Завершение…")
        elif self.eta_seconds is None:
            self.progress_detail.setText("Оцениваю оставшееся время…")

    def _update_eta_label(self) -> None:
        if self.eta_seconds is None or self.eta_started_at is None:
            return
        elapsed = int(time.monotonic() - self.eta_started_at)
        remaining = max(0, self.eta_seconds - elapsed)
        if remaining:
            self.progress_detail.setText(
                f"Осталось примерно {format_duration(remaining)}"
            )
        else:
            self.progress_detail.setText("Почти готово…")

    def _tick_eta(self) -> None:
        if self.process_kind != "backend" or self.eta_seconds is None:
            return
        self._update_eta_label()

    def _reset_eta(self) -> None:
        self.eta_timer.stop()
        self.eta_seconds = None
        self.eta_started_at = None

    def _process_finished(self, exit_code: int, _exit_status) -> None:
        self._read_process_output()
        if self.output_buffer.strip():
            self._handle_output_line(self.output_buffer.strip())
            self.output_buffer = ""

        kind = self.process_kind
        was_cancelled = self.cancel_requested

        if kind == "backend":
            self._reset_eta()
            if was_cancelled:
                self.status_label.setText("Распознавание остановлено")
                self.progress_detail.setText("Остановлено")
            elif exit_code == 0:
                self.progress_bar.setRange(0, 100)
                self.progress_bar.setValue(100)
                self.status_label.setText(
                    "Готово. Текст сохранён рядом с исходным файлом."
                )
                self.progress_detail.setText("Завершено")
            else:
                self.status_label.setText("Распознавание завершилось с ошибкой")
                self.progress_detail.setText("Проверь сообщение об ошибке")

        elif kind == "gpu_install":
            if was_cancelled:
                self.status_label.setText("Установка NVIDIA-компонента отменена")
            elif exit_code == 0:
                self.status_label.setText("NVIDIA CUDA/cuDNN установлены и проверены")
                self.progress_bar.setRange(0, 100)
                self.progress_bar.setValue(100)
                self.accelerator_label.setText("NVIDIA CUDA 12 · готова к проверке инференсом")
            else:
                self.status_label.setText("Не удалось установить NVIDIA-компонент")
                self.progress_detail.setText(
                    "Проверь сообщение об ошибке. Незавершённую загрузку можно продолжить повторно."
                )

        elif kind == "download":
            if was_cancelled:
                self.status_label.setText("Загрузка отменена")
                self.progress_detail.setText("Частичная загрузка сохранена")
            elif exit_code == 0:
                self.model_ready[self._selected_model()] = True
                self.progress_bar.setRange(0, 100)
                self.progress_bar.setValue(100)
                self.status_label.setText("Модель успешно загружена")
                self.progress_detail.setText("Проверка пройдена")
                self.model_state_label.setText("Модель загружена")
                self.model_state_label.setStyleSheet("color:#35735a;")
            else:
                self.status_label.setText("Не удалось загрузить модель")
                self.progress_detail.setText("Попробуй ещё раз")
                self._refresh_models()

        elif kind == "status":
            self.status_label.setText(
                "Модели проверены. Выбери файл и нажми «Распознать»."
            )
            if self.model_ready.get(self._selected_model(), False):
                self.model_state_label.setText("Модель загружена")
                self.model_state_label.setStyleSheet("color:#35735a;")
            else:
                self.model_state_label.setText("Нужно загрузить")
                self.model_state_label.setStyleSheet("color:#687383;")

        self._cleanup_process()

    def _process_error(self, _error) -> None:
        if self.process and self.process.state() == QProcess.NotRunning:
            self.status_label.setText(
                "Ошибка запуска: " + self.process.errorString()
            )
            self.progress_detail.setText("Не удалось запустить процесс")
            self._cleanup_process()

    def _cancel_process(self) -> None:
        if not self.process:
            return
        self.cancel_requested = True
        self.status_label.setText("Останавливаю…")
        self.progress_detail.setText("Останавливаю процесс…")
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
        self.eta_timer.stop()
        self._update_controls()

    def _update_controls(self, *_args) -> None:
        if not hasattr(self, "model_combo"):
            return
        busy = self.process is not None
        selected = self._selected_model()
        index = self.model_combo.currentIndex()
        self.model_description.setText(MODELS[index][2])
        self.choose_button.setEnabled(not busy)
        self.gpu_button.setVisible(self._nvidia_driver() is not None)
        self.gpu_button.setEnabled(not busy and self._nvidia_driver() is not None and self._cuda_runtime_dir() is None)
        self.model_combo.setEnabled(not busy)
        self.language_combo.setEnabled(not busy)
        ready = self.model_ready.get(selected, False)
        label = MODELS[index][0].split(" — ")[0].replace("Whisper ", "")
        self.download_button.setText("Модель загружена" if ready else f"Загрузить {label}")
        self.download_button.setEnabled(not busy and not ready)
        self.run_button.setEnabled(
            not busy and self.source is not None and ready
        )
        self.stop_button.setEnabled(busy)
        self.open_button.setEnabled(bool(self.output and self.output.is_file()))
        self.copy_button.setEnabled(bool(self.transcript.toPlainText().strip()))
        if ready and not busy:
            self.model_state_label.setText("Модель загружена")
            self.model_state_label.setStyleSheet("color:#35735a;")
        elif not ready and not busy and self.process_kind != "status":
            self.model_state_label.setText("Нужно загрузить")
            self.model_state_label.setStyleSheet("color:#687383;")

    def _open_output(self) -> None:
        if self.output and self.output.is_file():
            os.startfile(str(self.output))

    def _copy_text(self) -> None:
        QApplication.clipboard().setText(self.transcript.toPlainText())

    def closeEvent(self, event) -> None:
        self._reset_eta()
        if self.process:
            self.process.terminate()
            self.process.waitForFinished(2500)
        event.accept()


def main() -> int:
    app = QApplication(sys.argv)
    app.setApplicationName(APP_NAME)
    window = MainWindow()
    window.show()
    return app.exec()


if __name__ == "__main__":
    raise SystemExit(main())
