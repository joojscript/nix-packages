#!/usr/bin/env python3
import json
import re
import subprocess
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
manifest = json.loads((ROOT / "packaging/updates.json").read_text())


def request_json(url):
    request = urllib.request.Request(url, headers={"User-Agent": "joojscript-nix-packages-update-check"})
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)


def fetch_hash(url):
    result = subprocess.run(
        ["nix", "store", "prefetch-file", "--json", url],
        check=True,
        capture_output=True,
        text=True,
    )
    return json.loads(result.stdout)["hash"]


def current_version(source):
    match = re.search(r'(?m)^\s*version\s*=\s*"([^"]+)"', source)
    return match.group(1) if match else "latest"


def version_replacement(source, latest):
    match = re.search(r'(?m)^(\s*version\s*=\s*")([^"]+)(";)', source)
    if not match:
        return None
    old = match.group(2)
    value = latest if old.startswith("v") == latest.startswith("v") else f"v{latest}"
    return {"old": match.group(0), "new": f'{match.group(1)}{value}{match.group(3)}'}


def hash_replacements(source, hashes):
    matches = list(re.finditer(r'(?m)(sha256|hash)\s*=\s*"(sha256-[^"]+)"', source))
    if len(matches) < len(hashes):
        raise SystemExit("Not enough pinned hashes found in package source")
    return [
        {"old": match.group(0), "new": match.group(0).replace(match.group(2), new_hash)}
        for match, new_hash in zip(matches, hashes)
    ]


updates = []
for item in manifest.values():
    source_path = ROOT / item["sourceFile"]
    source = source_path.read_text()
    current = current_version(source)
    replacements = []
    release_url = item["releases"]
    latest = current

    if item["updateStrategy"] in {"github-release-assets", "github-source", "versioned-url"}:
        release = request_json(release_url)
        latest = release["tag_name"].lstrip("v")
        if current.lstrip("v") != latest:
            replacement = version_replacement(source, latest)
            if replacement:
                replacements.append(replacement)
            if item["updateStrategy"] == "github-source":
                archive = f"https://github.com/{item['repo']}/archive/refs/tags/{release['tag_name']}.tar.gz"
                replacements.extend(hash_replacements(source, [fetch_hash(archive)]))
            else:
                hashes = []
                for template in item["assets"].values():
                    name = template.replace("${version}", latest)
                    asset = next((asset for asset in release["assets"] if asset["name"] == name), None)
                    if asset is None:
                        raise SystemExit(f"Missing release asset {name} for {item['package']}")
                    hashes.append(fetch_hash(asset["browser_download_url"]))
                replacements.extend(hash_replacements(source, hashes))
                if item.get("replaceUrlVersion"):
                    replacements.append({
                        "old": item["replaceUrlVersion"].replace("${version}", current.lstrip("v")),
                        "new": item["replaceUrlVersion"].replace("${version}", latest),
                    })
            release_url = release["html_url"]

    elif item["updateStrategy"] == "moving-url":
        new_hash = fetch_hash(item["latestAsset"])
        pinned = re.findall(r'(?m)(?:sha256|hash)\s*=\s*"(sha256-[^"]+)"', source)
        if not pinned or pinned[0] != new_hash:
            replacements.extend(hash_replacements(source, [new_hash]))
        if item.get("releaseApi"):
            release = request_json(item["releaseApi"])
            latest = release["tag_name"].lstrip("v")
            if current.lstrip("v") != latest:
                replacement = version_replacement(source, latest)
                if replacement:
                    replacements.insert(0, replacement)
                if item.get("replaceUrlVersion"):
                    replacements.append({
                        "old": item["replaceUrlVersion"].replace("${version}", current.lstrip("v")),
                        "new": item["replaceUrlVersion"].replace("${version}", latest),
                    })
            release_url = release["html_url"]

    if replacements:
        updates.append({
            "package": item["package"],
            "current": current,
            "latest": latest,
            "upstream": item["upstream"],
            "release": release_url,
            "sourceFile": item["sourceFile"],
            "replacements": replacements,
        })

print(json.dumps(updates, indent=2, sort_keys=True))
