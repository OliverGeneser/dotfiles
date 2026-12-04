#!/usr/bin/env bash
# Update the turso-cli overlay (buildGoModule) to the latest GitHub release:
# version, src hash and vendorHash.
source "$(dirname "$0")/lib.sh"

tag=$(latest_tag tursodatabase/turso-cli)
new=${tag#v}
check_version "$new"
cur=$(overlay_get turso-cli version)
echo "turso-cli: current $cur, latest $new"
if [ "$new" = "$cur" ]; then
  out updated false
  exit 0
fi

src_hash=$(prefetch --unpack "https://github.com/tursodatabase/turso-cli/archive/refs/tags/v${new}.tar.gz")
overlay_set turso-cli version "$new"
overlay_set turso-cli hash "$src_hash"

# vendorHash: build goModules with a fake hash and read the expected one
# from the mismatch error.
overlay_set turso-cli vendorHash "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
log=$(build_with_overlay turso-cli.goModules 2>&1 || true)
vendor_hash=$(grep -oP 'got:\s*\Ksha256-[A-Za-z0-9+/=]+' <<<"$log" | head -1 || true)
if [ -z "$vendor_hash" ]; then
  tail -n 30 <<<"$log"
  echo "Failed to extract vendorHash from the build log" >&2
  exit 1
fi
overlay_set turso-cli vendorHash "$vendor_hash"
git diff -- "$OVERLAY"

build_with_overlay turso-cli
out updated true
out version "$new"
out release_age_days "$(release_age_days tursodatabase/turso-cli "v${new}")"
