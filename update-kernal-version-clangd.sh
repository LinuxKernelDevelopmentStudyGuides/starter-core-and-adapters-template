#!/usr/bin/env bash
# Update kernel header and project include paths in .clangd.
# Usage: ./update-kernal-version-clangd.sh [path/to/.clangd]
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
config_file="${1:-$script_dir/.clangd}"
kernel_version="$(uname -r)"
kernel_headers="/usr/src/linux-headers-$kernel_version"
common_headers="/usr/src/linux-headers-${kernel_version%-*}"

if (( $# > 1 )); then
  printf 'Usage: %s [path/to/.clangd]\n' "$0" >&2
  exit 1
fi

if [[ ! -f "$config_file" ]]; then
  printf 'Error: configuration file not found: %s\n' "$config_file" >&2
  exit 1
fi

if [[ ! -f "$kernel_headers/include/generated/autoconf.h" ]]; then
  printf 'Error: kernel headers are missing or incomplete: %s\n' "$kernel_headers" >&2
  printf 'Install the headers for %s before running this script.\n' "$kernel_version" >&2
  exit 1
fi

# Some Ubuntu packages keep common headers in a separate directory.
# Other packages put all headers in the directory with the full kernel version.
if [[ ! -d "$common_headers/include" ]]; then
  common_headers="$kernel_headers"
fi

project_dir="$(cd -- "$(dirname -- "$config_file")" && pwd)"
# Escape the path for a YAML double-quoted value and a sed replacement.
include_root="${project_dir//\\/\\\\}"
include_root="${include_root//\"/\\\"}"
include_root="${include_root//$'\t'/\\t}"
include_root="${include_root//$'\r'/\\r}"
include_root="${include_root//$'\n'/\\n}"
include_root="$(printf '%s' "$include_root" | sed 's/[\\&@]/\\&/g')"

temp_file="$(mktemp "${config_file}.tmp.XXXXXX")"
trap 'rm -f -- "$temp_file"' EXIT

sed -E \
  -e "s@/usr/src/linux-headers-[0-9][0-9.]*-[0-9]+-[^/[:space:]]+/@$kernel_headers/@g" \
  -e "s@/usr/src/linux-headers-[0-9][0-9.]*-[0-9]+/@$common_headers/@g" \
  -e "s@^    (# core-include: |-[[:blank:]].* # core-include: )(driver|userspace)\$@    - \"-I$include_root/\2/core/include\" # core-include: \2@" \
  "$config_file" > "$temp_file"

if cmp -s -- "$config_file" "$temp_file"; then
  printf 'No changes needed in %s for kernel %s.\n' "$config_file" "$kernel_version"
  exit 0
fi

cp -p -- "$config_file" "${config_file}.bak"
chmod --reference="$config_file" "$temp_file"
mv -- "$temp_file" "$config_file"

printf 'Updated %s for kernel %s.\n' "$config_file" "$kernel_version"
printf 'Backup: %s.bak\n' "$config_file"
printf 'Restart clangd in Neovim with :lsp restart\n'
