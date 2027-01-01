# SPDX-License-Identifier: Apache-2.0
# Exercise the registered packages on a CPU-only host. Run outside Pkg.test.
using Pkg
import VortexCUDA_jll

mktempdir() do env
    Pkg.activate(env)
    Pkg.add(["Vortex", "VortexStreams"])
    withenv("VORTEX_LIBRARY" => VortexCUDA_jll.libvortex_cuda_ffi) do
        Pkg.test(["Vortex", "VortexStreams"])
    end
end
