#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
out_file="$root_dir/site/src/data/packages.json"
mkdir -p "$(dirname "$out_file")"
python3 "$root_dir/scripts/generate-site-assets.py"

cd "$root_dir"
NIXPKGS_ALLOW_UNFREE=1 nix eval --impure --json --expr '
  let
    packages = (builtins.getFlake (toString ./. )).packages.x86_64-linux;
    normalizeLicense = license:
      if builtins.isAttrs license then
        (license.spdxId or license.fullName or "Unknown")
      else "Unknown";
  in
  builtins.mapAttrs
    (name: package: {
      inherit name;
      version = package.version or "unknown";
      description = package.meta.description or "";
      homepage = package.meta.homepage or "";
      license = normalizeLicense (package.meta.license or { });
      platforms = package.meta.platforms or [ ];
      mainProgram = package.meta.mainProgram or "";
    })
    packages
' | nix run nixpkgs#jq -- --sort-keys '.' > "$out_file"

nix run nixpkgs#jq -- --slurpfile icons "$root_dir/site/src/data/icon-map.json" 'to_entries | map(.value.icon = $icons[0][.key]) | from_entries' "$out_file" > "$out_file.tmp"
mv "$out_file.tmp" "$out_file"

printf 'Generated %s\n' "$out_file"
