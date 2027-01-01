# SPDX-License-Identifier: Apache-2.0
using Test
import Aqua
import VortexCUDA_jll as GPU

include("parity.jl")

@testset "Combined native provider" begin
    @test GPU.is_available()
    @test GPU.libvortex_ffi == GPU.libvortex_cuda_ffi == GPU.get_libvortex_ffi_path()
    root = GPU.artifact_dir
    @test isfile(joinpath(root, "include", "vortex_cuda.h"))
    @test read(joinpath(root, "include", "vortex.h")) ==
          read(joinpath(cpu_artifact(), "include", "vortex.h"))
    cpu = joinpath(cpu_artifact(), "lib", "libvortex_ffi.so")
    @test verify_provider(cpu, GPU.libvortex_cuda_ffi) >= 280
    @test_throws ArgumentError GPU.select_provider!(:invalid)
end

@testset "Provider choice takes effect on restart" begin
    mktempdir() do dir
        # Keep preferences and any extra dependency mapping out of the user's project.
        project = Base.active_project()
        for file in ("Project.toml", "Manifest.toml")
            cp(joinpath(dirname(project), file), joinpath(dir, file))
        end
        julia = Base.julia_cmd()
        check = """
            import Vortex_jll
            using Libdl
            lib = Vortex_jll.libvortex_ffi
            @assert realpath(lib) == realpath(ARGS[1])
            @assert (dlsym_e(dlopen(lib), :vx_cuda_abi_version) != C_NULL) == (ARGS[2] == "cuda")
        """
        withenv("VORTEX_LIBRARY" => nothing, "JULIA_PROJECT" => dir) do
            Base.set_active_project(joinpath(dir, "Project.toml"))
            try
                cpu = joinpath(cpu_artifact(), "lib", "libvortex_ffi.so")
                cuda = GPU.libvortex_cuda_ffi
                @test GPU.select_provider!(:cuda) === nothing
                @test success(run(`$julia --startup-file=no --project=$dir -e $check $cuda cuda`))
                withenv("VORTEX_LIBRARY" => cpu) do
                    @test success(run(`$julia --startup-file=no --project=$dir -e $check $cpu cpu`))
                end
                @test GPU.select_provider!(:cpu) === nothing
                @test success(run(`$julia --startup-file=no --project=$dir -e $check $cpu cpu`))
            finally
                Base.set_active_project(project)
            end
        end
    end
end

@testset "Package quality" begin
    Aqua.test_all(GPU)
end
