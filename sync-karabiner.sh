#!/usr/bin/env bash
#
# Sync Karabiner Elements complex modifications between this repo and the
# local Karabiner config directory. Shows a diff and asks before copying.

set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_dir="${script_dir}/mac/karabiner/complex_modifications"
system_dir="${HOME}/.config/karabiner/assets/complex_modifications"

usage() {
  cat <<USAGE
Usage: $(basename "$0") <install|import>

  install   Copy config files from this repo to the filesystem
  import    Copy config files from the filesystem into this repo

Repo:       ${repo_dir}
Filesystem: ${system_dir}

Files that exist only in the destination are left alone.
USAGE
}

if [ "$#" -ne 1 ]; then
  usage >&2
  exit 1
fi

case "$1" in
  install) src="$repo_dir"; dest="$system_dir" ;;
  import)  src="$system_dir"; dest="$repo_dir" ;;
  -h|--help) usage; exit 0 ;;
  *)
    echo "Unrecognized argument: $1" >&2
    usage >&2
    exit 1
    ;;
esac

shopt -s nullglob
files=("$src"/*.json)
if [ "${#files[@]}" -eq 0 ]; then
  echo "No .json files found in ${src}" >&2
  exit 1
fi

# Diff from dest to src, so "+" lines are what the copy would add.
changed=()
for file in "${files[@]}"; do
  target="${dest}/$(basename "$file")"
  old="$target"
  [ -e "$target" ] || old=/dev/null

  status=0
  diff -u "$old" "$file" || status=$?
  case "$status" in
    0) ;;
    1) changed+=("$file") ;;
    *) echo "diff failed for ${file}" >&2; exit "$status" ;;
  esac
done

if [ "${#changed[@]}" -eq 0 ]; then
  echo "Already up to date."
  exit 0
fi

echo
echo "Files to copy to ${dest}:"
for file in "${changed[@]}"; do
  name="$(basename "$file")"
  if [ -e "${dest}/${name}" ]; then
    echo "  ${name} (overwrite)"
  else
    echo "  ${name} (new)"
  fi
done

reply=
read -r -p "Continue? [y/N] " reply || true
case "$reply" in
  y|Y|yes|YES) ;;
  *) echo "Aborted."; exit 1 ;;
esac

mkdir -p "$dest"
cp "${changed[@]}" "$dest/"
echo "Copied ${#changed[@]} file(s)."
