#!/usr/bin/env python3
"""Download catalog artwork into the static site without executing fetched files."""
import json
import mimetypes
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
manifest = json.loads((ROOT / "packaging/updates.json").read_text())
out_dir = ROOT / "site/public/icons"
out_dir.mkdir(parents=True, exist_ok=True)
icon_map = {}


def download(url: str, target: Path) -> bool:
    request = urllib.request.Request(url, headers={"User-Agent": "joojscript-nix-packages-site"})
    with urllib.request.urlopen(request, timeout=30) as response:
        data = response.read(2 * 1024 * 1024 + 1)
        content_type = response.headers.get_content_type()
    if len(data) > 2 * 1024 * 1024:
        raise ValueError(f"icon is larger than 2 MiB: {url}")
    if not (data.startswith(b"\x89PNG") or data.startswith(b"\xff\xd8\xff") or data.startswith(b"RIFF")):
        raise ValueError(f"icon is not a supported raster image ({content_type}): {url}")
    target.write_bytes(data)
    return True


def write_fallback(name: str, target: Path) -> None:
    letter = name[:1].upper()
    target.write_text(
        f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" role="img" aria-label="{name} icon">
  <rect width="128" height="128" rx="28" fill="#f5f5f7"/>
  <text x="64" y="83" fill="#101012" font-family="sans-serif" font-size="64" font-weight="700" text-anchor="middle">{letter}</text>
</svg>'''
    )


for name, item in manifest.items():
    target = out_dir / f"{name}.png"
    try:
        download(item["iconUrl"], target)
        icon_map[name] = f"/nix-packages/icons/{name}.png"
        print(f"Downloaded icon for {name}")
    except Exception as error:
        print(f"Using fallback icon for {name}: {error}")
        fallback = target.with_suffix(".svg")
        write_fallback(name, fallback)
        if target.exists():
            target.unlink()
        icon_map[name] = f"/nix-packages/icons/{name}.svg"

(ROOT / "site/src/data/icon-map.json").write_text(json.dumps(icon_map, indent=2, sort_keys=True) + "\n")
