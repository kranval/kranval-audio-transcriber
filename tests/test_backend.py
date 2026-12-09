import sys
import types
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "Backend"))

import backend  # noqa: E402


class BackendTests(unittest.TestCase):
    def test_whisper_uses_selected_model_and_language(self):
        fake_model = Mock()
        fake_model.transcribe.return_value = {"text": "recognized words"}
        fake_whisper = types.SimpleNamespace(
            load_model=Mock(return_value=fake_model)
        )

        with patch.dict(sys.modules, {"whisper": fake_whisper}):
            result = backend.transcribe(Path("/tmp/example.wav"), "whisper-medium", "Russian")

        fake_whisper.load_model.assert_called_once_with("medium")
        fake_model.transcribe.assert_called_once_with(
            "/tmp/example.wav", fp16=False, verbose=False, language="ru"
        )
        self.assertEqual(result, "recognized words")

    def test_qwen_uses_pinned_local_snapshot(self):
        fake_result = types.SimpleNamespace(text="распознанный текст")
        fake_transcribe = Mock(return_value=fake_result)
        fake_qwen = types.SimpleNamespace(transcribe=fake_transcribe)
        fake_download = Mock(return_value="/models/qwen06")
        fake_hub = types.SimpleNamespace(snapshot_download=fake_download)

        with patch.dict(sys.modules, {
            "huggingface_hub": fake_hub,
            "mlx_qwen3_asr": fake_qwen,
        }):
            result = backend.transcribe(Path("/tmp/example.m4a"), "qwen06", "auto")

        fake_download.assert_called_once_with(
            repo_id="Qwen/Qwen3-ASR-0.6B",
            revision="5eb144179a02acc5e5ba31e748d22b0cf3e303b0",
            allow_patterns=backend.QWEN_ALLOW_PATTERNS,
            local_files_only=True,
        )
        fake_transcribe.assert_called_once_with(
            "/tmp/example.m4a",
            model="/models/qwen06",
            verbose=True,
        )
        self.assertEqual(result, "распознанный текст")

    def test_unknown_engine_is_rejected(self):
        with self.assertRaises(ValueError):
            backend.transcribe(Path("/tmp/example.wav"), "not-a-model", "auto")


if __name__ == "__main__":
    unittest.main()
