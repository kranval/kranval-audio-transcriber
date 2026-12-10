import importlib.util
import sys
import tempfile
import types
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

ROOT = Path(__file__).resolve().parents[1]
MODULE_PATH = ROOT / "Backend" / "model_manager.py"
SPEC = importlib.util.spec_from_file_location("kranval_model_manager", MODULE_PATH)
model_manager = importlib.util.module_from_spec(SPEC)
sys.modules[SPEC.name] = model_manager
SPEC.loader.exec_module(model_manager)


class ModelManagerTests(unittest.TestCase):
    def test_human_size_bytes(self):
        self.assertEqual(model_manager.human_size(0), "0.0 Б")
        self.assertEqual(model_manager.human_size(1024), "1.0 КБ")
        self.assertEqual(model_manager.human_size(1024 * 1024), "1.0 МБ")

    def test_whisper_model_mapping(self):
        self.assertEqual(model_manager.WHISPER_MODELS["whisper-base"], "base")
        self.assertEqual(model_manager.WHISPER_MODELS["whisper-small"], "small")
        self.assertEqual(model_manager.WHISPER_MODELS["whisper-large"], "large-v3")
        self.assertEqual(model_manager.WHISPER_MODELS["whisper-turbo"], "large-v3-turbo")

    def test_qwen_model_mapping(self):
        self.assertEqual(model_manager.QWEN_MODELS["qwen06"], "Qwen/Qwen3-ASR-0.6B")
        self.assertEqual(model_manager.QWEN_MODELS["qwen17"], "Qwen/Qwen3-ASR-1.7B")

    def test_qwen_revisions_are_immutable_commit_ids(self):
        self.assertEqual(
            model_manager.QWEN_REVISIONS["qwen06"],
            "5eb144179a02acc5e5ba31e748d22b0cf3e303b0",
        )
        self.assertEqual(
            model_manager.QWEN_REVISIONS["qwen17"],
            "7278e1e70fe206f11671096ffdd38061171dd6e5",
        )
        self.assertTrue(all(len(value) == 40 for value in model_manager.QWEN_REVISIONS.values()))

    def test_qwen_cache_check_uses_pinned_revision(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            (directory / "config.json").write_text("{}", encoding="utf-8")
            (directory / "vocab.json").write_text("{}", encoding="utf-8")
            (directory / "merges.txt").write_text("#version: 0.2\n", encoding="utf-8")
            (directory / "model.safetensors").write_bytes(b"0" * (1024 * 1024 + 1))
            download = Mock(return_value=temporary)
            fake_hub = types.SimpleNamespace(snapshot_download=download)
            with patch.dict(sys.modules, {"huggingface_hub": fake_hub}):
                ready, size = model_manager.qwen_is_ready(
                    model_manager.QWEN_MODELS["qwen06"],
                    model_manager.QWEN_REVISIONS["qwen06"],
                )

        download.assert_called_once_with(
            repo_id="Qwen/Qwen3-ASR-0.6B",
            revision="5eb144179a02acc5e5ba31e748d22b0cf3e303b0",
            allow_patterns=model_manager.ALLOW_PATTERNS,
            local_files_only=True,
        )
        self.assertTrue(ready)
        self.assertGreater(size, 1024 * 1024)

    def test_allow_patterns_include_weights_and_tokenizer(self):
        self.assertIn("*.safetensors", model_manager.ALLOW_PATTERNS)
        self.assertIn("*.json", model_manager.ALLOW_PATTERNS)
        self.assertIn("*.txt", model_manager.ALLOW_PATTERNS)


if __name__ == "__main__":
    unittest.main()
