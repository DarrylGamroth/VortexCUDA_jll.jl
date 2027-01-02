# SPDX-License-Identifier: Apache-2.0
using Libdl
import Artifacts
import Vortex_jll

# Compare against the installed CPU artifact even when the process selects another library.
function cpu_artifact()
    manifest = joinpath(pkgdir(Vortex_jll), "Artifacts.toml")
    return Artifacts.artifact_path(Artifacts.artifact_hash("Vortex", manifest))
end

function vortex_symbols(library)
    exports = readlines(`nm -D --defined-only --format=posix $library`)
    return Set(first(split(line)) for line in exports if startswith(line, "vx_"))
end

function verify_provider(cpu, cuda)
    required = vortex_symbols(cpu)
    "vx_abi_version" in required || error("invalid reference library")
    missing = setdiff(required, vortex_symbols(cuda))
    isempty(missing) || error("missing CPU API symbols: ", join(sort!(collect(missing)), ", "))
    dlopen(cuda, RTLD_NOW | RTLD_LOCAL) do handle
        for abi in (:vx_abi_version, :vx_stream_abi_version, :vx_cuda_abi_version)
            ccall(dlsym(handle, abi), UInt32, ()) == 1 || error("expected version 1 for $abi")
        end
        for symbol in (:vx_cuda_session_new_on_device, :vx_cuda_device_batches_next_tensor,
                       :vx_cuda_array_sink_open_file_block_rows, :vx_cuda_packer_new,
                       :vx_observation_open, :vx_observation_tail, :vx_observation_rows,
                       :vx_observation_window, :vx_observation_verify,
                       :vx_observation_get_stats, :vx_observation_release, :vx_observation_free,
                       :vx_history_open, :vx_history_follow, :vx_history_export,
                       :vx_history_project, :vx_history_bounds, :vx_history_read,
                       :vx_history_release, :vx_history_reader_free, :vx_history_free)
            dlsym(handle, symbol)
        end
    end
    return length(required)
end
