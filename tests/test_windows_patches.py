import importlib.util
import pathlib
import re
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
PATCH_DIR = ROOT / "Windows" / "patches"


def load_patch(name):
    path = PATCH_DIR / name
    spec = importlib.util.spec_from_file_location(path.stem, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class WindowsBuildPatchTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.site = pathlib.Path(self.temp.name)

    def test_ctranslate2_patch_replaces_pkg_resources_lookup_and_is_idempotent(self):
        package = self.site / "ctranslate2"
        package.mkdir()
        source = "import sys\nif sys.platform == \"win32\":\n    import pkg_resources\n\n    module_name = sys.modules[__name__].__name__\n    package_dir = pkg_resources.resource_filename(module_name, \"\")\n"
        (package / "__init__.py").write_text(source, encoding="utf-8")
        patch = load_patch("ctranslate2_windows_compat.py")
        self.assertTrue(patch.patch(self.site))
        self.assertFalse(patch.patch(self.site))
        result = (package / "__init__.py").read_text(encoding="utf-8")
        self.assertIn("from importlib.resources import files", result)
        self.assertIn("package_dir = str(files(module_name))", result)
        self.assertNotIn("pkg_resources", result)

    def test_ctranslate2_patch_rejects_unexpected_upstream_source(self):
        package = self.site / "ctranslate2"
        package.mkdir()
        (package / "__init__.py").write_text("import sys\n", encoding="utf-8")
        patch = load_patch("ctranslate2_windows_compat.py")
        with self.assertRaisesRegex(RuntimeError, "Expected exactly one"):
            patch.patch(self.site)

    def test_faster_whisper_patch_makes_pyav_optional_and_is_idempotent(self):
        package = self.site / "faster_whisper"
        package.mkdir()
        source = "from typing import BinaryIO\nimport av\nimport numpy as np\n\ndef decode_audio(input_file):\n    resampler = av.audio.resampler.AudioResampler(\n"
        (package / "audio.py").write_text(source, encoding="utf-8")
        patch = load_patch("patch_faster_whisper_no_pyav.py")
        self.assertTrue(patch.patch(self.site))
        self.assertFalse(patch.patch(self.site))
        result = (package / "audio.py").read_text(encoding="utf-8")
        self.assertIn("except ImportError", result)
        self.assertIn("av = None", result)
        self.assertIn("if av is None:", result)
        self.assertIn("Path decoding requires optional PyAV", result)

    def test_faster_whisper_patch_rejects_unexpected_upstream_source(self):
        package = self.site / "faster_whisper"
        package.mkdir()
        (package / "audio.py").write_text("import numpy as np\n", encoding="utf-8")
        patch = load_patch("patch_faster_whisper_no_pyav.py")
        with self.assertRaisesRegex(RuntimeError, "Expected one Faster-Whisper"):
            patch.patch(self.site)

    def test_runtime_lock_excludes_pyav_and_hash_pins_all_packages(self):
        lock = (ROOT / "Windows" / "requirements.lock.txt").read_text(encoding="utf-8")
        pins = re.findall(r"(?m)^([A-Za-z0-9_.-]+)==([^\s\\]+)", lock)
        self.assertGreaterEqual(len(pins), 30)
        self.assertNotIn("av", {name.lower() for name, _ in pins})
        for name, _version in pins:
            block = re.search(
                rf"(?ms)^{re.escape(name)}==.*?(?=^[A-Za-z0-9_.-]+==|^# The following packages|\Z)",
                lock,
            )
            self.assertIsNotNone(block, name)
            self.assertRegex(block.group(0), r"--hash=sha256:[0-9a-f]{64}")

    def test_build_uses_process_exit_code_for_ffmpeg_and_drops_unused_player(self):
        script = (ROOT / "Windows" / "build.ps1").read_text(encoding="utf-8")
        self.assertIn("$FfmpegProcess.ExitCode -ne 0", script)
        self.assertIn('Join-Path $FfmpegRuntimeDir "bin\\ffplay.exe"', script)


    def test_ffmpeg_license_bundle_has_matrix_and_patent_notices(self):
        bundle = ROOT / "Windows" / "ffmpeg-third-party-licenses"
        required = [
            bundle / "README.md",
            bundle / "active-components.json",
            bundle / "ACTIVE_COMPONENT_LICENSE_MATRIX.md",
            bundle / "github" / "libaribcaption-LICENSE.txt",
            bundle / "non-github" / "OpenCORE-AMR-NOTICE",
            bundle / "patents" / "AOMedia-PATENT-LICENSE-1.0.txt",
            bundle / "patents" / "libvpx-PATENT-NOTICE.txt",
            bundle / "provenance" / "ffmpeg-buildconf.txt",
        ]
        for path in required:
            self.assertTrue(path.is_file(), str(path))
        matrix = (bundle / "ACTIVE_COMPONENT_LICENSE_MATRIX.md").read_text(encoding="utf-8")
        self.assertIn("not legal advice", matrix)
        self.assertNotIn("Source license needs file-level/manual review", matrix)

    def test_build_copies_complete_ffmpeg_license_bundle_to_installer(self):
        script = (ROOT / "Windows" / "build.ps1").read_text(encoding="utf-8")
        self.assertIn('$FfmpegThirdPartyNotices = Join-Path $PSScriptRoot "ffmpeg-third-party-licenses"', script)
        self.assertIn('$FfmpegNoticeTarget = Join-Path $ThirdPartyLicenseDir "FFmpeg"', script)
        self.assertIn("Get-ChildItem -LiteralPath $FfmpegThirdPartyNotices", script)
        self.assertIn("Copy-Item -LiteralPath $_.FullName -Destination $FfmpegNoticeTarget -Recurse -Force", script)


if __name__ == "__main__":
    unittest.main()
