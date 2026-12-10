import sys
import types
import unittest
import wave
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import Mock, patch

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "Backend"))

import backend  # noqa: E402


class BackendTests(unittest.TestCase):
    def setUp(self):
        self.temp = TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.wav = Path(self.temp.name) / "normalized.wav"
        samples = np.array([0, 16384, -16384, 32767], dtype="<i2")
        with wave.open(str(self.wav), "wb") as output:
            output.setnchannels(1)
            output.setsampwidth(2)
            output.setframerate(16_000)
            output.writeframes(samples.tobytes())

    def test_loads_normalized_pcm_wav_as_float32(self):
        audio = backend.load_normalized_audio(self.wav)
        self.assertEqual(audio.dtype, np.float32)
        self.assertEqual(audio.shape, (4,))
        np.testing.assert_allclose(audio, [0.0, 0.5, -0.5, 32767 / 32768], atol=1e-6)

    def test_rejects_wav_with_wrong_sample_rate(self):
        bad = Path(self.temp.name) / "wrong-rate.wav"
        with wave.open(str(bad), "wb") as output:
            output.setnchannels(1)
            output.setsampwidth(2)
            output.setframerate(48_000)
            output.writeframes(np.zeros(100, dtype="<i2").tobytes())
        with self.assertRaisesRegex(ValueError, "16 kHz"):
            backend.load_normalized_audio(bad)

    def test_whisper_receives_in_memory_audio_and_language(self):
        fake_model = Mock()
        fake_model.transcribe.return_value = {"text": "recognized words"}
        fake_whisper = types.SimpleNamespace(load_model=Mock(return_value=fake_model))
        audio = np.zeros(16_000, dtype=np.float32)

        with patch.object(backend, "load_normalized_audio", return_value=audio), \
             patch.dict(sys.modules, {"whisper": fake_whisper}):
            result = backend.transcribe(self.wav, "whisper-medium", "Russian")

        fake_whisper.load_model.assert_called_once_with("medium", device="cpu")
        args, kwargs = fake_model.transcribe.call_args
        self.assertIs(args[0], audio)
        self.assertEqual(kwargs, {"fp16": False, "verbose": False, "language": "ru"})
        self.assertEqual(result, "recognized words")

    def test_qwen_receives_in_memory_audio_and_pinned_local_snapshot(self):
        fake_result = types.SimpleNamespace(text="распознанный текст")
        fake_transcribe = Mock(return_value=fake_result)
        fake_qwen = types.SimpleNamespace(transcribe=fake_transcribe)
        fake_download = Mock(return_value="/models/qwen06")
        fake_hub = types.SimpleNamespace(snapshot_download=fake_download)
        audio = np.zeros(16_000, dtype=np.float32)

        with patch.object(backend, "load_normalized_audio", return_value=audio), \
             patch.dict(sys.modules, {"huggingface_hub": fake_hub, "mlx_qwen3_asr": fake_qwen}):
            result = backend.transcribe(self.wav, "qwen06", "auto")

        fake_download.assert_called_once_with(
            repo_id="Qwen/Qwen3-ASR-0.6B",
            revision="5eb144179a02acc5e5ba31e748d22b0cf3e303b0",
            allow_patterns=backend.QWEN_ALLOW_PATTERNS,
            local_files_only=True,
        )
        args, kwargs = fake_transcribe.call_args
        self.assertIs(args[0], audio)
        self.assertEqual(kwargs, {"model": "/models/qwen06", "verbose": True})
        self.assertEqual(result, "распознанный текст")

    def test_unknown_engine_is_rejected(self):
        with patch.object(backend, "load_normalized_audio", return_value=np.zeros(1, dtype=np.float32)):
            with self.assertRaises(ValueError):
                backend.transcribe(self.wav, "not-a-model", "auto")


if __name__ == "__main__":
    unittest.main()
