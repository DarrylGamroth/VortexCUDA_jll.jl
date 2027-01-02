#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright the Vortex contributors
# Cargo.lock pins the stream crates used by this Vortex revision.
set -euo pipefail
base=${VORTEX_GIT_BASE:-https://github.com/DarrylGamroth}
revision=3c6addce390c8615369d75407cc0854079a9d776
mkdir -- "${1:?usage: ./build-native.sh NEW_DIRECTORY}"
cd -- "$1"
git init -q -b build vortex
cd vortex
git fetch --depth=1 "$base/vortex" "$revision"
git checkout -q --detach "$revision"
test "$(git rev-parse HEAD)" = "$revision"
export CUDA_PATH=${CUDA_PATH:-/usr/local/cuda}
export PATH="$CUDA_PATH/bin:$PATH"
export VORTEX_CUDA_ARCH_FLAGS='-gencode=arch=compute_75,code=[sm_75,sm_80,sm_86,sm_90,sm_100,sm_120,compute_75]'
export CARGO_PROFILE_RELEASE_STRIP=debuginfo
cargo +stable build --release --locked -p vortex-cuda-ffi --features stream
