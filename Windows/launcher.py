from __future__ import annotations

import ctypes
import os
import subprocess
import sys
from pathlib import Path


CREATE_NO_WINDOW = 0x08000000


def show_error(message: str) -> None:
    try:
        ctypes.windll.user32.MessageBoxW(None, message, "kranval audio", 0x10)
    except Exception:
        pass


def main() -> int:
    app_root = Path(sys.executable).resolve().parent
    powershell = Path(os.environ.get("SystemRoot", r"C:\Windows")) / (
        r"System32\WindowsPowerShell\v1.0\powershell.exe"
    )
    startup_script = app_root / "Start.ps1"

    if not powershell.is_file():
        show_error("Не найден Windows PowerShell.")
        return 2
    if not startup_script.is_file():
        show_error("Не найден Start.ps1. Переустанови или распакуй kranval audio заново.")
        return 2

    environment = os.environ.copy()
    environment.setdefault("PYTHONUTF8", "1")
    environment.setdefault("PYTHONNOUSERSITE", "1")

    try:
        subprocess.Popen(
            [
                str(powershell),
                "-NoProfile",
                "-ExecutionPolicy",
                "Bypass",
                "-WindowStyle",
                "Hidden",
                "-File",
                str(startup_script),
            ],
            cwd=str(app_root),
            env=environment,
            creationflags=CREATE_NO_WINDOW,
            close_fds=True,
        )
    except OSError as exc:
        show_error(f"Не удалось запустить kranval audio:\n{exc}")
        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
