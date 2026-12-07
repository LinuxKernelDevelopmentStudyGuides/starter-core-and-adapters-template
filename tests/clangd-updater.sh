#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
temp_dir="$(mktemp -d)"
trap 'rm -rf -- "$temp_dir"' EXIT
project_dir="$temp_dir/core & adapters@local"
mkdir -- "$project_dir"
cp -- "$repo_dir"/{.clangd,Makefile,update-kernal-version-clangd.sh} "$project_dir/"

make -C "$project_dir" all
config_file="$project_dir/.clangd"
grep -Fqx -- "    - \"-I$project_dir/driver/core/include\" # core-include: driver" "$config_file"
grep -Fqx -- "    - \"-I$project_dir/userspace/core/include\" # core-include: userspace" "$config_file"
cmp -- "$repo_dir/.clangd" "$config_file.bak"

cp -- "$config_file" "$temp_dir/first-run"
make -C "$project_dir" all
cmp -- "$temp_dir/first-run" "$config_file"
cmp -- "$repo_dir/.clangd" "$config_file.bak"

for tree in driver userspace; do
  header="$project_dir/$tree/core/include/probe.h"
  mkdir -p -- "$(dirname -- "$header")"
  printf '%s\n' '_Static_assert(__STDC_VERSION__ == 201112L, "expected C11");' > "$header"
  clangd --enable-config --check="$header" --log=error
done
