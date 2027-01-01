#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright the Vortex contributors
# Build the combined CUDA and CPU provider from two sibling checkouts in a fresh directory.
set -euo pipefail
# Allow unpublished commits to be tested from sibling local Git repositories.
base=${VORTEX_GIT_BASE:-https://github.com/DarrylGamroth}
mkdir -- "${1:?usage: ./build-native.sh NEW_DIRECTORY}"
cd -- "$1"
fetch() {
    git init -q -b build "$1"
    git -C "$1" fetch --depth=1 "$base/$1" "$2"
    git -C "$1" checkout -q --detach "$2"
    test "$(git -C "$1" rev-parse HEAD)" = "$2"
}
fetch vortex 486877e31a3cd08e8b7561037b29ab06de79eef5
fetch vortex-stream 8c3bfe1279bfe74e9d1d3fe220eed572d46b185f
cd vortex
export CUDA_PATH=${CUDA_PATH:-/usr/local/cuda}
export PATH="$CUDA_PATH/bin:$PATH"
export VORTEX_CUDA_ARCH_FLAGS='-gencode=arch=compute_75,code=[sm_75,sm_80,sm_86,sm_90,sm_100,sm_120,compute_75]'
export CARGO_PROFILE_RELEASE_STRIP=debuginfo
cargo +stable build --release --locked -p vortex-cuda-ffi --features stream
