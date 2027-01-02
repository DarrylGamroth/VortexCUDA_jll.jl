# VortexCUDA_jll.jl

[![CI](https://github.com/DarrylGamroth/VortexCUDA_jll.jl/actions/workflows/ci.yml/badge.svg)](https://github.com/DarrylGamroth/VortexCUDA_jll.jl/actions/workflows/ci.yml)
[![Coverage](https://codecov.io/gh/DarrylGamroth/VortexCUDA_jll.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/DarrylGamroth/VortexCUDA_jll.jl)

An optional prebuilt CUDA provider for [Vortex.jl](https://github.com/DarrylGamroth/Vortex.jl)
and [VortexStreams.jl](https://github.com/DarrylGamroth/VortexStreams.jl).
CPU users can keep the default [Vortex_jll](https://github.com/DarrylGamroth/Vortex_jll.jl)
without installing this package or CUDA.jl.

## Enable CUDA for a project

Start Julia with the intended project active, for example `julia --project=.`.
Add the registry once alongside General, then install the packages.

```julia
using Pkg
Pkg.Registry.add(Pkg.RegistrySpec(url = "https://github.com/DarrylGamroth/PackageRegistry.git"))
Pkg.add(["Vortex", "VortexStreams", "VortexCUDA_jll", "CUDA"])

# Vortex 0.1.2 or later
import Vortex, VortexStreams
# Load CUDA.jl now or later, including after a CPU scan.
import CUDA
@assert Vortex.capabilities().cuda == 1
@assert CUDA.functional()
```

Vortex 0.1.2 and later automatically use the combined library when CUDA.jl
and VortexCUDA_jll are installed in the active project before Vortex loads.
Importing CUDA.jl activates GPU methods. Choose CPU or GPU per operation
with `Vortex.scan` or `Vortex.cuscan`. No selector or restart is needed to
alternate between them. Installing a missing dependency after Vortex loads
requires a fresh process so outstanding native handles stay valid.

### Older clients and custom providers

For Vortex 0.1.1 and earlier, import VortexCUDA_jll, run
`VortexCUDA_jll.select_provider!(:cuda)` and restart Julia. This stores
an absolute path in `LocalPreferences.toml` and may add the Vortex_jll
UUID to the project's extras. To clear that override, call
`VortexCUDA_jll.select_provider!(:cpu)` and restart. This restores the
client's default selection, including automatic selection on newer versions.

For a single process, set the higher-priority override before importing either
Julia client or Vortex_jll in a fresh Julia session.

```julia
import VortexCUDA_jll
ENV["VORTEX_LIBRARY"] = VortexCUDA_jll.libvortex_cuda_ffi
import CUDA, Vortex, VortexStreams
```

Use one provider for the lifetime of the process. Never exchange handles or
finalizers between separately loaded native providers.

## Binary support

Version 0.1.3+0 targets x86-64 Linux with glibc 2.39 or newer. Planned
file recording requires io_uring. [Heap and memfd feeds](https://github.com/DarrylGamroth/VortexStreams.jl#volatile-streams-and-early-checkpoints)
use host memory and run without io_uring. GPU operations require a
compatible NVIDIA driver and device.
The library loads without CUDA.jl or an installed CUDA toolkit. DuckDB is disabled.

* `libvortex_ffi` and `libvortex_cuda_ffi` point to one library implementing
  the core, stream and CUDA v1 ABIs. Headers are in `include/` under
  `VortexCUDA_jll.artifact_dir`.
* CPU code includes runtime-dispatched AVX2 and AVX-512 kernels.
* GPU kernels include SM 75, 80, 86, 90, 100 and 120 images plus compute 75 PTX.
  Qualify the target device, GPUDirect Storage and DMA-BUF separately.

## Verification

With General and DarrylGamroth/PackageRegistry installed, run in this checkout on
Linux with GNU binutils. The tests compare the core header and every exported
`vx_` symbol against the CPU artifact, exercise selection in fresh processes,
and run Aqua. The integration test runs both registered Julia client test suites
against the combined provider.

```sh
export VORTEX_TEST_URING_DIR=/dev/shm
julia --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test()'
julia --startup-file=no --project=. test/integration.jl
```

CI runs these checks on Julia LTS and stable with CPU runners. Codecov tracks
Julia wrapper coverage from stable. Dependabot checks GitHub Actions weekly.
For GPU validation use the CUDA-enabled project above on a supported host.

```sh
julia --startup-file=no --project=. -e 'import Vortex; include(joinpath(pkgdir(Vortex), "test", "cuda.jl"))'
julia --startup-file=no --project=. -e 'import VortexStreams; include(joinpath(pkgdir(VortexStreams), "test", "cuda.jl"))'
```

## Rebuild the native provider

The v1 stream ABI adds nine history functions for bounded heap and memfd
recordings and early file queries. It also includes window reductions and
all eight bounded observation functions.
Both JLL recipes use [Vortex at `3c6addce3`](https://github.com/DarrylGamroth/vortex/commit/3c6addce390c8615369d75407cc0854079a9d776)
and [vortex-stream at `eb49616`](https://github.com/DarrylGamroth/vortex-stream/commit/eb4961674b980771328d459a855d1cb3cf75e71c).
The fork pins the stream crates in Cargo.toml and Cargo.lock. Both
providers should use the same fork revision for core and stream ABI parity.

[build-native.sh](build-native.sh) verifies the Vortex revision and builds with
the locked Cargo dependencies. The CPU bindings and CUDA implementation
are in the fork. No release patches are needed. For a local mirror, set
`VORTEX_GIT_BASE` to a parent URL containing `vortex`. Cargo fetches
the pinned stream sources independently.

The shipped 0.1.0+0 artifact and its checksums are unchanged. To reproduce
it, use the [original recipe](https://github.com/DarrylGamroth/VortexCUDA_jll.jl/blob/a451c0d7f3069612f15cdde579a7a4ed4e154afb/build-native.sh).
Building requires rustup, a C/C++ toolchain, libclang, Git and the CUDA
toolkit. Set `CUDA_PATH` if it is outside `/usr/local/cuda`. For a new
release, test against the CPU artifact built from the same pins and
update the version and download tag before packaging.

```sh
build=$(mktemp -d)
./build-native.sh "$build/src"
julia --project="$build/reference" -e 'using Pkg; Pkg.add("Vortex_jll")'
julia --project="$build/reference" pack.jl \
    "$build/src/vortex/target/release/libvortex_cuda_ffi.so" \
    "$build/src/vortex" "$build/dist"
```

[pack.jl](pack.jl) verifies ABI parity before creating an archive and updating
[Artifacts.toml](Artifacts.toml). Pkg checks the archive SHA-256 and unpacked
tree on installation. The package is distributed under [Apache-2.0](LICENSE).
