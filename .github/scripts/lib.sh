# shellcheck shell=bash
# Shared helpers for the update-<package>.sh scripts used by
# .github/workflows/update-packages.yml. Run from the repository root.
#
# Contract for every update script:
# - exit 0 and output `updated=false` when the package is already current
# - otherwise edit the files, verify the build, then output `updated=true`,
#   `version=<new version>` and `release_age_days=<days since release>`
# - exit non-zero on any failure (the job fails, no PR is opened)
#
# These scripts run in the read-only `update` job; the `pr` job re-checks
# their patch with validate-update.sh before opening a PR.

set -euo pipefail

OVERLAY=overlays/default.nix

# Write a step output (falls back to stdout when run locally).
out() {
  echo "$1=$2" >>"${GITHUB_OUTPUT:-/dev/stdout}"
}

github_api() {
  local auth=()
  if [ -n "${GH_TOKEN:-}" ]; then
    auth=(-H "Authorization: Bearer ${GH_TOKEN}")
  fi
  curl -fsSL "${auth[@]}" -H "Accept: application/vnd.github+json" "https://api.github.com/$1"
}

# Tag of the latest GitHub release, e.g. `latest_tag oven-sh/bun`.
latest_tag() {
  github_api "repos/$1/releases/latest" | jq -er .tag_name
}

# Whole days since release `<tag>` of `<repo>` was published.
release_age_days() {
  local published
  published=$(github_api "repos/$1/releases/tags/$2" | jq -er .published_at)
  echo $((($(date +%s) - $(date -d "$published" +%s)) / 86400))
}

# Versions come from upstream tag names and are written into Nix code and
# sed expressions, so refuse anything that isn't a plain version string.
check_version() {
  if [[ ! $1 =~ ^[0-9][0-9A-Za-z.+_-]{0,63}$ ]]; then
    echo "Refusing suspicious version string: '$1'" >&2
    exit 1
  fi
}

# SRI hash of a URL; pass --unpack for tarball sources.
prefetch() {
  nix store prefetch-file --json "$@" | jq -er .hash
}

# `overlay_get <overlay> <attr>` / `overlay_set <overlay> <attr> <value>`:
# read or replace `<attr> = "...";` inside `<overlay> = self: super: { ... };`.
overlay_get() {
  sed -n "/^    $1 = self: super:/,/^    };/ s/.*[^A-Za-z]$2 = \"\([^\"]*\)\".*/\1/p" "$OVERLAY" | head -1
}
overlay_set() {
  sed -i "/^    $1 = self: super:/,/^    };/ s|\([^A-Za-z]\)$2 = \"[^\"]*\"|\1$2 = \"$3\"|" "$OVERLAY"
}

# Build `pkgs.<attr>` (or any expression using `pkgs`) with
# overlays.upstreams applied. Extra args are passed to `nix build`.
build_with_overlay() {
  local attr=$1
  shift
  nix build --no-link "$@" --impure --expr "
    let
      flake = builtins.getFlake \"git+file://$PWD\";
      pkgs = import flake.inputs.nixpkgs {
        system = \"x86_64-linux\";
        overlays = [ flake.overlays.upstreams ];
        config.allowUnfree = true;
      };
    in pkgs.$attr"
}
