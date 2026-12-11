import contextlib
import io
import sys
import types
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from types import SimpleNamespace
from unittest.mock import Mock, patch
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
import importlib.util
_spec = importlib.util.spec_from_file_location("windows_backend", ROOT / "Windows" / "backend.py")
backend = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = backend
_spec.loader.exec_module(backend)

class BackendTests(unittest.TestCase):
    def setUp(self):
        self.temp = TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.source = Path(self.temp.name) / "sample.wav"
        self.source.write_bytes(b"mock audio")
        self.model = Path(self.temp.name) / "model"

    def test_model_repositories_are_pinned_whisper_repositories(self):
        self.assertEqual(set(backend.MODEL_REPOS), {"whisper-base", "whisper-small", "whisper-medium", "whisper-large", "whisper-turbo"})
        for repo, revision in backend.MODEL_REPOS.values():
            self.assertTrue(repo.startswith(("Systran/", "mobiuslabsgmbh/")))
            self.assertRegex(revision, r"^[0-9a-f]{40}$")

    def test_rejects_unknown_model_before_touching_source(self):
        with self.assertRaises(ValueError):
            backend.transcribe(self.source, "qwen3", "Russian")

    def test_rejects_missing_source(self):
        with patch.object(backend, "model_path_for") as resolve:
            with self.assertRaises(FileNotFoundError):
                backend.transcribe(self.source.with_name("missing.wav"), "whisper-small", "Russian")
        resolve.assert_not_called()

    def _fake_whisper(self):
        model = Mock()
        module = types.ModuleType("faster_whisper")
        module.WhisperModel = Mock(return_value=model)
        return module, model

    def test_cpu_uses_int8_and_converts_language(self):
        module, model = self._fake_whisper()
        model.transcribe.return_value = (iter([SimpleNamespace(text=" hello", end=5.0), SimpleNamespace(text=" world", end=10.0)]), SimpleNamespace(duration=10.0))
        output = io.StringIO()
        with patch.dict(sys.modules, {"faster_whisper": module}), contextlib.redirect_stdout(output):
            text = backend._transcribe_once(np.array([0.25], dtype=np.float32), self.model, "cpu", "Russian")
        self.assertEqual(text, "hello world")
        self.assertEqual(module.WhisperModel.call_args.kwargs["compute_type"], "int8")
        self.assertEqual(model.transcribe.call_args.kwargs["language"], "ru")
        self.assertIn("PROGRESS:0.50000", output.getvalue())
        self.assertIn("PROGRESS:1", output.getvalue())

    def test_auto_language_is_passed_as_none(self):
        module, model = self._fake_whisper()
        model.transcribe.return_value = (iter([]), SimpleNamespace(duration=0.0))
        with patch.dict(sys.modules, {"faster_whisper": module}), contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(backend._transcribe_once(np.array([0.25], dtype=np.float32), self.model, "cpu", "auto"), "")
        self.assertIsNone(model.transcribe.call_args.kwargs["language"])

    def test_gpu_uses_float16(self):
        module, model = self._fake_whisper()
        model.transcribe.return_value = (iter([]), SimpleNamespace(duration=0.0))
        with patch.dict(sys.modules, {"faster_whisper": module}), contextlib.redirect_stdout(io.StringIO()):
            backend._transcribe_once(np.array([0.25], dtype=np.float32), self.model, "cuda", "English")
        self.assertEqual(module.WhisperModel.call_args.kwargs["device"], "cuda")
        self.assertEqual(module.WhisperModel.call_args.kwargs["compute_type"], "float16")
        self.assertEqual(model.transcribe.call_args.kwargs["language"], "en")

    def test_cpu_selection_calls_backend(self):
        audio = np.array([0.1, 0.2], dtype=np.float32)
        with patch.object(backend, "model_path_for", return_value=self.model) as resolve, patch.object(backend, "_decode_audio", return_value=audio) as decode, patch.object(backend, "_transcribe_once", return_value="done") as run, patch.dict("os.environ", {"KRANVAL_WHISPER_DEVICE": "cpu"}):
            self.assertEqual(backend.transcribe(self.source, "whisper-small", "Russian"), "done")
        resolve.assert_called_once_with("whisper-small")
        decode.assert_called_once_with(self.source)
        run.assert_called_once_with(audio, self.model, "cpu", "Russian")

    def test_cuda_setup_failure_falls_back_to_cpu(self):
        fake_ct2 = types.ModuleType("ctranslate2")
        fake_ct2.__file__ = str(self.model / "ctranslate2.pyd")
        fake_ct2.get_cuda_device_count = Mock(return_value=1)
        audio = np.array([0.1, 0.2], dtype=np.float32)
        with patch.dict(sys.modules, {"ctranslate2": fake_ct2}), patch.object(backend, "model_path_for", return_value=self.model), patch.object(backend, "_decode_audio", return_value=audio), patch.object(backend.os, "add_dll_directory", create=True, return_value=Mock()), patch.dict("os.environ", {"KRANVAL_WHISPER_DEVICE": "cuda"}, clear=False), patch.object(backend, "_transcribe_once", return_value="cpu result") as run, contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(backend.transcribe(self.source, "whisper-small", "Russian"), "cpu result")
        run.assert_called_once_with(audio, self.model, "cpu", "Russian")

    def test_cuda_inference_failure_retries_once_on_cpu(self):
        fake_ct2 = types.ModuleType("ctranslate2")
        fake_ct2.__file__ = str(self.model / "ctranslate2.pyd")
        fake_ct2.get_cuda_device_count = Mock(return_value=1)
        runtime = Path(self.temp.name) / "cuda"
        runtime.mkdir()
        for name in ("cublas64_12.dll", "cublasLt64_12.dll", "cudnn_ops_infer64_8.dll", "cudnn_cnn_infer64_8.dll"):
            (runtime / name).write_bytes(b"dll")
        audio = np.array([0.1, 0.2], dtype=np.float32)
        with patch.dict(sys.modules, {"ctranslate2": fake_ct2}), patch.object(backend, "model_path_for", return_value=self.model), patch.object(backend, "_decode_audio", return_value=audio), patch.object(backend.os, "add_dll_directory", create=True, return_value=Mock()), patch.object(backend.ctypes, "WinDLL", create=True, return_value=Mock()), patch.dict("os.environ", {"KRANVAL_WHISPER_DEVICE": "cuda", "KRANVAL_CUDA_RUNTIME": str(runtime)}, clear=False), patch.object(backend, "_transcribe_once", side_effect=[RuntimeError("CUDA out of memory"), "cpu result"]) as run, contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(backend.transcribe(self.source, "whisper-small", "Russian"), "cpu result")
        self.assertEqual([call.args[2] for call in run.call_args_list], ["cuda", "cpu"])


    def test_ffmpeg_decoder_returns_16khz_float32_numpy(self):
        samples = np.array([-0.5, 0.0, 0.5], dtype="<f4")
        completed = SimpleNamespace(returncode=0, stdout=samples.tobytes(), stderr=b"")
        with patch.object(backend, "_ffmpeg_executable", return_value=Path(self.temp.name) / "ffmpeg.exe"), patch.object(backend.subprocess, "run", return_value=completed) as run:
            audio = backend._decode_audio(self.source)
        np.testing.assert_allclose(audio, samples)
        self.assertEqual(audio.dtype, np.float32)
        command = run.call_args.args[0]
        self.assertIn("16000", command)
        self.assertIn("f32le", command)
        self.assertIn("0:a:0", command)

    def test_ffmpeg_decoder_reports_decode_errors(self):
        completed = SimpleNamespace(returncode=1, stdout=b"", stderr=b"invalid input")
        with patch.object(backend, "_ffmpeg_executable", return_value=Path(self.temp.name) / "ffmpeg.exe"), patch.object(backend.subprocess, "run", return_value=completed):
            with self.assertRaisesRegex(RuntimeError, "invalid input"):
                backend._decode_audio(self.source)

    def test_non_cuda_error_is_not_swallowed(self):
        with patch.object(backend, "model_path_for", return_value=self.model), patch.object(backend, "_decode_audio", return_value=np.array([0.1], dtype=np.float32)), patch.dict("os.environ", {"KRANVAL_WHISPER_DEVICE": "cpu"}, clear=False), patch.object(backend, "_transcribe_once", side_effect=RuntimeError("bad audio")):
            with self.assertRaisesRegex(RuntimeError, "bad audio"):
                backend.transcribe(self.source, "whisper-small", "Russian")

if __name__ == "__main__":
    unittest.main()
