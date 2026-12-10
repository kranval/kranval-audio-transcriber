#!/usr/bin/env python3
"""Add the embedded CPython distribution to a CycloneDX Python SBOM."""

from __future__ import annotations

import json
import sys
from pathlib import Path


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit("Usage: augment_sbom.py <sbom.cdx.json>")

    path = Path(sys.argv[1])
    document = json.loads(path.read_text(encoding="utf-8"))
    components = document.setdefault("components", [])

    additions = [
        {
            "type": "framework",
            "name": "CPython",
            "version": "3.12.16",
            "purl": "pkg:generic/cpython@3.12.16",
            "licenses": [{"license": {"id": "PSF-2.0"}}],
            "externalReferences": [
                {"type": "website", "url": "https://www.python.org/"}
            ],
            "description": "Embedded CPython interpreter and standard library.",
        },
        {
            "type": "framework",
            "name": "Python Build Standalone",
            "version": "20261208",
            "purl": "pkg:generic/python-build-standalone@20261208",
            "licenses": [{"license": {"id": "MPL-2.0"}}],
            "externalReferences": [
                {
                    "type": "vcs",
                    "url": "https://github.com/astral-sh/python-build-standalone",
                }
            ],
            "description": "Upstream distribution used to produce the relocatable CPython runtime bundled with kranval audio.",
        },
    ]

    additions.append(
        {
            "type": "application",
            "name": "FFmpeg",
            "version": "8.1.4",
            "purl": "pkg:generic/ffmpeg@8.1.4",
            "licenses": [{"license": {"id": "LGPL-2.1-or-later"}}],
            "description": "Bundled LGPL-only native media decoder; built for macOS 14+ Apple Silicon from official FFmpeg source with GPL, nonfree and version3 components disabled.",
        }
    )

    existing = {
        (component.get("name"), component.get("version"))
        for component in components
    }
    for component in additions:
        if (component["name"], component["version"]) not in existing:
            components.append(component)

    path.write_text(
        json.dumps(document, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
