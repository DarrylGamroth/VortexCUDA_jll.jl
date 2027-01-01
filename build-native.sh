#!/usr/bin/env bash
# Build the combined CUDA and CPU provider into a fresh directory using the released source patch.
set -euo pipefail
mkdir "${1:?usage: ./build-native.sh NEW_DIRECTORY}"
cd "$1"
fetch() {
    git init -q -b build "$1"
    git -C "$1" fetch --depth=1 "https://github.com/DarrylGamroth/$1.git" "$2"
    git -C "$1" checkout -q --detach "$2"
}
fetch vortex dbb05aa271ab9a0039d73f29cf0e5c204e2f35a1
fetch vortex-stream 8d0a2b3fa167cbf041c840b8fc6c53eba7d6cd14
curl --fail --location --retry 3 -o vortex-julia.patch \
    https://github.com/DarrylGamroth/Vortex_jll.jl/releases/download/Vortex-v0.1.0%2B0/vortex-julia.patch
echo 'ea7f2480d0e854cb653624ec4ed044a13a77e6d6349b4d48e6383dcd2758013e  vortex-julia.patch' | sha256sum -c
cd vortex
git apply ../vortex-julia.patch
curl --fail --location --retry 3 -o ../vortex-cuda.patch \
    https://github.com/DarrylGamroth/VortexCUDA_jll.jl/releases/download/VortexCUDA-v0.1.0%2B0/vortex-cuda.patch
echo 'f6c7db8342190062f1c7df3675407025b3d2a6f977895140b684f314fc242f69  ../vortex-cuda.patch' | sha256sum -c
git apply ../vortex-cuda.patch
export CUDA_PATH=${CUDA_PATH:-/usr/local/cuda}
export PATH="$CUDA_PATH/bin:$PATH"
export VORTEX_CUDA_ARCH_FLAGS='-gencode=arch=compute_75,code=[sm_75,sm_80,sm_86,sm_90,sm_100,sm_120,compute_75]'
export CARGO_PROFILE_RELEASE_STRIP=debuginfo
cargo +stable build --release --locked -p vortex-cuda-ffi --features stream
