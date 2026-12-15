#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: update-pinned-images [options] [FILE...]

Update digest-pinned container image references (tag@sha256:...) in Nix files
to the digest currently published by the registry.

With no FILE arguments, scans all tracked *.nix files in the repository.

Options:
  -n, --check, --dry-run  Report available updates without modifying files
                          (exits 1 if any image is stale)
  -h, --help              Show this help

Examples:
  update-pinned-images
  update-pinned-images --check
  update-pinned-images system/services/virtualisation/gluetun/default.nix
EOF
}

check_only=false
args=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    -n | --check | --dry-run)
      check_only=true
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    --)
      shift
      args+=("$@")
      break
      ;;
    -*)
      echo "error: unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
    *)
      args+=("$1")
      shift
      ;;
  esac
done

if ! command -v skopeo >/dev/null 2>&1; then
  echo "error: skopeo is required but was not found in PATH" >&2
  exit 1
fi

files=()
if (( ${#args[@]} > 0 )); then
  files=("${args[@]}")
else
  if ! root=$(git rev-parse --show-toplevel 2>/dev/null); then
    echo "error: not inside a git repository; pass FILE arguments explicitly" >&2
    exit 1
  fi
  while IFS= read -r file; do
    files+=("$root/$file")
  done < <(git -C "$root" grep -l -E '@sha256:[0-9a-f]{64}' -- '*.nix' || true)
fi

if (( ${#files[@]} == 0 )); then
  echo "No digest-pinned image references found."
  exit 0
fi

declare -A resolved=()
declare -A failed_refs=()

updated_images=0
updated_files=0
failed=0

for file in "${files[@]}"; do
  if [[ ! -f "$file" ]]; then
    echo "error: no such file: $file" >&2
    failed=$((failed + 1))
    continue
  fi

  # Preserve trailing newlines lost by command substitution.
  content=$(cat "$file"; printf x)
  content=${content%x}
  new_content=$content
  file_changed=false

  while IFS= read -r old_ref; do
    [[ -n "$old_ref" ]] || continue

    ref=${old_ref%@sha256:*}
    old_digest="sha256:${old_ref##*@sha256:}"

    if [[ -v "failed_refs[$ref]" ]]; then
      continue
    fi
    if [[ ! -v "resolved[$ref]" ]]; then
      if ! digest=$(skopeo inspect --format '{{.Digest}}' "docker://$ref" 2>/dev/null); then
        echo "FAILED   $ref (registry query failed; keeping pinned digest)" >&2
        failed_refs["$ref"]=1
        failed=$((failed + 1))
        continue
      fi
      if [[ ! "$digest" =~ ^sha256:[0-9a-f]{64}$ ]]; then
        echo "FAILED   $ref (unexpected digest from registry: $digest)" >&2
        failed_refs["$ref"]=1
        failed=$((failed + 1))
        continue
      fi
      resolved["$ref"]=$digest
    fi

    digest=${resolved["$ref"]}
    if [[ "$digest" == "$old_digest" ]]; then
      echo "current  $ref"
      continue
    fi

    echo "update   $ref"
    echo "  old: $old_digest"
    echo "  new: $digest"
    new_content=${new_content//"$old_ref"/"${ref}@${digest}"}
    file_changed=true
    updated_images=$((updated_images + 1))
  done < <(grep -oE '[A-Za-z0-9._/-]+(:[A-Za-z0-9._-]+)?@sha256:[0-9a-f]{64}' "$file" | sort -u || true)

  if [[ "$file_changed" == true ]]; then
    if [[ "$check_only" == true ]]; then
      echo "would update $file"
    else
      printf '%s' "$new_content" > "$file"
      echo "wrote    $file"
      updated_files=$((updated_files + 1))
    fi
  fi
done

if (( failed > 0 )); then
  echo "error: $failed image(s) could not be checked" >&2
  exit 1
fi

if (( updated_images == 0 )); then
  echo "All pinned images are up to date."
  exit 0
fi

if [[ "$check_only" == true ]]; then
  echo "$updated_images image(s) have updates available."
  exit 1
fi

echo "Updated $updated_images image(s) across $updated_files file(s)."
