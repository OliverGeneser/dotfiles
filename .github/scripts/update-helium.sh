#!/usr/bin/env bash
# Update pkgs/helium (AppImage) to the latest helium-linux release.
# (nix-update runs here, in the read-only job; see update-packages.yml.)
source "$(dirname "$0")/lib.sh"

FILE=pkgs/helium/default.nix

# nixpkgs-unstable still ships nix-update 1.16.0, which is broken for clean
# git trees in CI (`nix flake metadata` reports a store path it never copies,
# so builtins.getFlake fails). Fixed upstream in v1.17.0.
# Pinned to the commit of v1.17.0 (tags can be moved).
nix run github:Mic92/nix-update/cfd5a600f21407748daa7b38cd5e370d868ce10e -- \
  --flake \
  --system x86_64-linux \
  --use-github-releases \
  helium

if git diff --quiet -- "$FILE"; then
  echo "helium: already up to date"
  out updated false
  exit 0
fi

# nix-update cannot prefetch the aarch64 hash on an x86_64 runner, so fetch
# it directly and patch only the aarch64 block.
new=$(grep -oP 'version = "\K[^"]+' "$FILE" | head -1)
check_version "$new"
arm_hash=$(prefetch "https://github.com/imputnet/helium-linux/releases/download/${new}/helium-${new}-arm64.AppImage")
sed -i "/aarch64-linux = pkgs.fetchurl/,/};/ s|hash = \"[^\"]*\"|hash = \"${arm_hash}\"|" "$FILE"
git diff -- "$FILE"

out updated true
out version "$new"
out release_age_days "$(release_age_days imputnet/helium-linux "$new")"
