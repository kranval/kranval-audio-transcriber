import importlib.util
import pathlib
import tempfile
import unittest
import zipfile
from unittest import mock

ROOT = pathlib.Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("kranval_gpu_runtime", ROOT / "Windows" / "gpu_runtime.py")
gpu = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gpu)

class GpuRuntimeTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = pathlib.Path(self.temp.name)
        self.wheel = self.root / "nvidia_test.whl"
        self.destination = self.root / "bin"
        self.notices = self.root / "notices"
        self.destination.mkdir()
        self.notices.mkdir()

    def write_wheel(self, members):
        with zipfile.ZipFile(self.wheel, "w", zipfile.ZIP_DEFLATED) as archive:
            for name, content in members.items():
                archive.writestr(name, content)
        return self.wheel

    def test_extracts_required_cublas_dll_with_casefolded_name(self):
        wheel = self.write_wheel({
            "nvidia/cublas/bin/cublas64_12.dll": b"cublas",
            "nvidia/cublas/bin/cublasLt64_12.dll": b"cublaslt",
            "nvidia/cublas-1.0.dist-info/LICENSE.txt": b"NVIDIA license",
            "nvidia/cublas-1.0.dist-info/METADATA": b"Name: nvidia-cublas-cu12\nVersion: 12.4.5.8\n",
        })
        extracted = gpu.extract_wheel_dlls(wheel, "nvidia/cublas/bin/", self.destination, self.notices, set())
        self.assertEqual({name.lower() for name in extracted}, {"cublas64_12.dll", "cublaslt64_12.dll"})
        self.assertTrue((self.destination / "cublasLt64_12.dll").is_file())
        self.assertGreaterEqual(len(list(self.notices.iterdir())), 2)
        self.assertTrue(list(self.notices.glob("*METADATA.txt")))

    def test_rejects_duplicate_dll_names_case_insensitively(self):
        wheel = self.write_wheel({"nvidia/cublas/bin/cublas64_12.dll": b"dll"})
        seen = {"cublas64_12.dll"}
        with self.assertRaisesRegex(RuntimeError, "повторяется DLL"):
            gpu.extract_wheel_dlls(wheel, "nvidia/cublas/bin/", self.destination, self.notices, seen)

    def test_rejects_missing_dlls_for_wheel_prefix(self):
        wheel = self.write_wheel({"nvidia/cublas/lib/not-a-runtime-file.txt": b"no dll"})
        with self.assertRaisesRegex(RuntimeError, "не найдены DLL"):
            gpu.extract_wheel_dlls(wheel, "nvidia/cublas/bin/", self.destination, self.notices, set())

    def test_rejects_path_traversal_member(self):
        wheel = self.write_wheel({"nvidia/cublas/bin/../cublas64_12.dll": b"bad"})
        with self.assertRaisesRegex(RuntimeError, "wheel:"):
            gpu.extract_wheel_dlls(wheel, "nvidia/cublas/bin/", self.destination, self.notices, set())

    def test_verify_runtime_detects_missing_dlls_before_loading(self):
        with self.assertRaisesRegex(RuntimeError, "NVIDIA DLL:"):
            gpu.verify_runtime(self.destination)

    def test_wheel_specs_are_hash_pinned_and_correctly_scoped(self):
        self.assertEqual(len(gpu.WHEELS), 2)
        for item in gpu.WHEELS:
            self.assertRegex(item["sha"], r"^[0-9a-f]{64}$")
            self.assertGreater(item["size"], 100_000_000)
            self.assertTrue(item["url"].startswith("https://files.pythonhosted.org/"))
            self.assertTrue(item["prefix"].endswith("/bin/"))
        self.assertEqual(set(gpu.REQUIRED_DLLS), {"cublas64_12.dll", "cublaslt64_12.dll", "cudnn_ops_infer64_8.dll", "cudnn_cnn_infer64_8.dll"})


    def test_install_requires_explicit_nvidia_eula_acceptance(self):
        with mock.patch.object(gpu.sys, "argv", ["gpu_runtime.py", "install"]):
            with mock.patch.object(gpu, "install") as install:
                self.assertEqual(gpu.main(), 2)
                install.assert_not_called()

    def test_install_accepts_the_exact_flag_used_by_the_ui(self):
        with mock.patch.object(
            gpu.sys,
            "argv",
            ["gpu_runtime.py", "install", "--nvidia-eula-accepted"],
        ):
            with mock.patch.object(gpu, "install") as install:
                self.assertEqual(gpu.main(), 0)
                install.assert_called_once_with()

if __name__ == "__main__":
    unittest.main()
