#!/usr/bin/env bash
# Update the beekeeper-studio overlay (release .deb) to the latest GitHub release.
source "$(dirname "$0")/lib.sh"

tag=$(latest_tag beekeeper-studio/beekeeper-studio)
new=${tag#v}
check_version "$new"
cur=$(overlay_get beekeeper-studio version)
echo "beekeeper-studio: current $cur, latest $new"
if [ "$new" = "$cur" ]; then
  out updated false
  exit 0
fi

hash=$(prefetch "https://github.com/beekeeper-studio/beekeeper-studio/releases/download/v${new}/beekeeper-studio_${new}_amd64.deb")
overlay_set beekeeper-studio version "$new"
overlay_set beekeeper-studio hash "$hash"
git diff -- "$OVERLAY"

build_with_overlay beekeeper-studio
out updated true
out version "$new"
out release_age_days "$(release_age_days beekeeper-studio/beekeeper-studio "v${new}")"
