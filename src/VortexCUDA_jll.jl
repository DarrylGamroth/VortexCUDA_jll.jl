# SPDX-License-Identifier: Apache-2.0

module VortexCUDA_jll

import JLLWrappers
import Preferences

JLLWrappers.@generate_main_file_header("VortexCUDA")
JLLWrappers.@generate_main_file("VortexCUDA", Base.UUID("701a9806-864a-4ba1-9992-6e690b7d987a"))

"""
    VortexCUDA_jll.select_provider!(provider::Symbol)

Set a local CUDA library override with `:cuda` or clear it with `:cpu`.
Changes take effect on restart. Vortex 0.1.2 and later select the combined
library automatically when CUDA and VortexCUDA_jll are both installed.
The explicit `VORTEX_LIBRARY` environment variable takes precedence.
This sets the local JLLWrappers library preference for Vortex_jll. Repeat
after moving the depot or updating the CUDA artifact.
"""
function select_provider!(provider::Symbol)
    provider in (:cpu, :cuda) || throw(ArgumentError("expected :cpu or :cuda"))
    provider === :cuda && !is_available() && error("No CUDA provider on this platform")
    path = provider === :cuda ? libvortex_cuda_ffi : nothing
    target = (Base.UUID("85f7f4a7-a12e-4ee9-8bd3-029d81bb7692"), "Vortex_jll")
    Preferences.set_preferences!(target, "libvortex_ffi_path" => path; force = true)
    return nothing
end

end
