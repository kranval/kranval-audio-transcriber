#!/usr/bin/env python3
"""Patch CTranslate2 4.4.0 to use the Python stdlib for its Windows DLL path."""
from __future__ import annotations

import argparse
from pathlib import Path

OLD = '    import pkg_resources\n\n    module_name = sys.modules[__name__].__name__\n    package_dir = pkg_resources.resource_filename(module_name, "")'
NEW = '    from importlib.resources import files\n\n    module_name = sys.modules[__name__].__name__\n    package_dir = str(files(module_name))'


def patch_file(path: Path) -> bool:
    text = path.read_text(encoding="utf-8")
    if NEW in text:
        return False
    if text.count(OLD) != 1:
        raise RuntimeError(f"Expected exactly one CTranslate2 Windows pkg_resources block in {path}.")
    path.write_text(text.replace(OLD, NEW, 1), encoding="utf-8", newline="\n")
    return True


def patch(site_packages: Path) -> bool:
    path = site_packages / "ctranslate2" / "__init__.py"
    if not path.is_file():
        raise FileNotFoundError(f"CTranslate2 package was not installed at {path}")
    changed = patch_file(path)
    text = path.read_text(encoding="utf-8")
    if "pkg_resources.resource_filename" in text or "from importlib.resources import files" not in text:
        raise RuntimeError("CTranslate2 Windows compatibility patch verification failed.")
    return changed


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("site_packages", type=Path)
    args = parser.parse_args()
    changed = patch(args.site_packages)
    print("CTRANSLATE2_PATCH_APPLIED" if changed else "CTRANSLATE2_PATCH_ALREADY_APPLIED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
