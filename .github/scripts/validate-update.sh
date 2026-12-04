#!/usr/bin/env bash
# Runs in the `pr` job of update-packages.yml, from the repository checkout
# (trusted), on the result uploaded by the read-only `update` job (untrusted:
# that job runs upstream code such as nix-update). Accepts only a plain
# version/hash bump of the one expected file, then applies it.
#
# Usage: validate-update.sh <result-dir> <allowed-file>
# Outputs: version=, release_age_days=
set -euo pipefail

dir=$1
allowed=$2
patch=$dir/changes.patch

fail() {
  echo "::error::Rejected update: $*" >&2
  exit 1
}
out() {
  echo "$1=$2" >>"${GITHUB_OUTPUT:-/dev/stdout}"
}

version=$(<"$dir/version")
age=$(<"$dir/release_age_days")
[[ $version =~ ^[0-9][0-9A-Za-z.+_-]{0,63}$ ]] || fail "suspicious version '$version'"
[[ $age =~ ^[0-9]{1,5}$ ]] || fail "suspicious release age '$age'"

# Exactly one modified file, no creations/deletions/mode changes/binaries.
files=$(git apply --numstat "$patch" | cut -f3-)
[ "$files" = "$allowed" ] || fail "patch touches '$files', expected '$allowed'"
summary=$(git apply --summary "$patch")
[ -z "$summary" ] || fail "patch creates, deletes or re-modes files: $summary"

# Every changed line must be a version or SRI-hash assignment, so nothing
# else (and no "${...}" interpolation) can be smuggled into Nix code.
bad=$(
  grep -E '^[+-]' "$patch" |
    grep -vE '^(\+\+\+|---) ' |
    grep -vE '^[+-][[:space:]]*version = "[0-9][0-9A-Za-z.+_-]{0,63}";$' |
    grep -vE '^[+-][[:space:]]*(hash|vendorHash) = "sha256-[A-Za-z0-9+/]{43}=";$' ||
    true
)
[ -z "$bad" ] || fail "unexpected changed lines:"$'\n'"$bad"
grep -E '^\+[^+]' "$patch" | grep -qF "version = \"$version\";" ||
  fail "patch does not set version $version"

git apply "$patch"
git diff
out version "$version"
out release_age_days "$age"
