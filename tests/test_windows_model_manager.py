import contextlib
import io
import sys
import types
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import Mock, patch

ROOT = Path(__file__).resolve().parents[1]
import importlib.util
_spec = importlib.util.spec_from_file_location("windows_model_manager", ROOT / "Windows" / "model_manager.py")
model_manager = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = model_manager
_spec.loader.exec_module(model_manager)

class ModelManagerTests(unittest.TestCase):
    def setUp(self):
        self.temp = TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.model = Path(self.temp.name)

    def make_valid_model(self):
        (self.model / "config.json").write_text("{}", encoding="utf-8")
        (self.model / "model.bin").write_bytes(b"x" * (5 * 1024 * 1024 + 1))
        (self.model / "tokenizer.json").write_text("{}", encoding="utf-8")
        return self.model

    def test_only_pinned_whisper_models_are_advertised(self):
        self.assertEqual(set(model_manager.MODELS), {"whisper-base", "whisper-small", "whisper-medium", "whisper-large", "whisper-turbo"})
        for repo, revision, _label in model_manager.MODELS.values():
            self.assertTrue(repo)
            self.assertRegex(revision, r"^[0-9a-f]{40}$")
        self.assertEqual(set(model_manager.ALLOW_PATTERNS), {"config.json", "model.bin", "preprocessor_config.json", "tokenizer.json", "vocabulary.json", "vocabulary.txt"})

    def test_valid_model_requires_config_model_and_tokenizer(self):
        self.assertTrue(model_manager.is_valid_model(self.make_valid_model()))

    def test_missing_tokenizer_invalidates_model(self):
        self.make_valid_model()
        (self.model / "tokenizer.json").unlink()
        self.assertFalse(model_manager.is_valid_model(self.model))

    def test_small_model_binary_is_rejected(self):
        self.make_valid_model()
        (self.model / "model.bin").write_bytes(b"tiny")
        self.assertFalse(model_manager.is_valid_model(self.model))

    def test_unknown_model_status_exits_with_code_two(self):
        with contextlib.redirect_stdout(io.StringIO()), self.assertRaises(SystemExit) as caught:
            model_manager.status("qwen3")
        self.assertEqual(caught.exception.code, 2)

    def test_status_reports_local_model_readiness(self):
        self.make_valid_model()
        output = io.StringIO()
        with patch.object(model_manager, "local_snapshot", return_value=self.model), contextlib.redirect_stdout(output):
            model_manager.status("whisper-small")
        self.assertRegex(output.getvalue().strip(), r"^MODEL_STATUS:whisper-small:1:\d+$")

    def test_local_snapshot_requests_pinned_revision_offline(self):
        fake = Mock(return_value=self.model)
        hub = types.ModuleType("huggingface_hub")
        hub.snapshot_download = fake
        with patch.dict(sys.modules, {"huggingface_hub": hub}):
            self.assertEqual(model_manager.local_snapshot("Systran/faster-whisper-small", "a" * 40), self.model)
        fake.assert_called_once_with(repo_id="Systran/faster-whisper-small", revision="a" * 40, allow_patterns=model_manager.ALLOW_PATTERNS, local_files_only=True)

    def test_local_snapshot_returns_none_when_cache_missing(self):
        hub = types.ModuleType("huggingface_hub")
        hub.snapshot_download = Mock(side_effect=RuntimeError("cache miss"))
        with patch.dict(sys.modules, {"huggingface_hub": hub}):
            self.assertIsNone(model_manager.local_snapshot("Systran/faster-whisper-small", "a" * 40))

    def test_snapshot_size_counts_files_recursively(self):
        self.make_valid_model()
        nested = self.model / "nested"
        nested.mkdir()
        (nested / "extra.txt").write_text("abc", encoding="utf-8")
        expected = sum(item.stat().st_size for item in self.model.rglob("*") if item.is_file())
        self.assertEqual(model_manager.snapshot_size(self.model), expected)

if __name__ == "__main__":
    unittest.main()
