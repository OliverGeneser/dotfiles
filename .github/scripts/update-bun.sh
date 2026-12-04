#!/usr/bin/env bash
# Update the bun overlay (prebuilt release zip) to the latest GitHub release.
source "$(dirname "$0")/lib.sh"

tag=$(latest_tag oven-sh/bun)
new=${tag#bun-v}
check_version "$new"
cur=$(overlay_get bun version)
echo "bun: current $cur, latest $new"
if [ "$new" = "$cur" ]; then
  out updated false
  exit 0
fi

hash=$(prefetch "https://github.com/oven-sh/bun/releases/download/bun-v${new}/bun-linux-x64.zip")
overlay_set bun version "$new"
overlay_set bun hash "$hash"
git diff -- "$OVERLAY"

build_with_overlay bun
out updated true
out version "$new"
out release_age_days "$(release_age_days oven-sh/bun "bun-v${new}")"
