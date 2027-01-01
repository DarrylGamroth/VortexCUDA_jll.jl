# SPDX-License-Identifier: Apache-2.0

using Pkg.Artifacts
using Base.BinaryPlatforms: HostPlatform, Platform, libc, triplet
include("test/parity.jl")

function package(library, source, destination)
    Sys.islinux() && Sys.ARCH == :x86_64 && libc(HostPlatform()) == "glibc" ||
        error("this recipe targets x86_64-linux-gnu")
    file = abspath(library)
    cpu = joinpath(cpu_artifact(), "lib", "libvortex_ffi.so")
    count = verify_provider(cpu, file)
    println("Verified all $count CPU exports")
    core = joinpath(source, "vortex-ffi", "cinclude", "vortex.h")
    cuda = joinpath(source, "vortex-cuda", "ffi", "cinclude", "vortex_cuda.h")
    read(core) == read(joinpath(cpu_artifact(), "include", "vortex.h")) ||
        error("the CPU and CUDA core headers differ")
    platform = Platform("x86_64", "linux"; libc = "glibc")
    hash = create_artifact() do root
        cp(file, joinpath(mkdir(joinpath(root, "lib")), "libvortex_cuda_ffi.so"))
        headers = mkdir(joinpath(root, "include"))
        for header in (core, cuda)
            cp(header, joinpath(headers, basename(header)))
        end
        cp(joinpath(@__DIR__, "LICENSE"), joinpath(root, "LICENSE"))
    end
    archive = joinpath(mkpath(abspath(destination)), "VortexCUDA-$(triplet(platform))-$hash.tar.gz")
    digest = archive_artifact(hash, archive)
    base = "https://github.com/DarrylGamroth/VortexCUDA_jll.jl/releases/download"
    url = "$base/VortexCUDA-v0.1.0%2B0/$(basename(archive))"
    bind_artifact!(joinpath(@__DIR__, "Artifacts.toml"), "VortexCUDA", hash;
                   platform, download_info = [(url, digest)], force = true)
    println("$archive  sha256=$digest")
end

length(ARGS) == 3 || error("usage: julia pack.jl LIBRARY VORTEX_SOURCE OUTPUT_DIRECTORY")
package(ARGS...)
