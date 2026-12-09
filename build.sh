#!/bin/sh
set -eu

project_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
mkdir -p "$project_dir/build"
cd "$project_dir/build"
cmake "$@" "$project_dir"
cmake --build . --target dma_alloc
