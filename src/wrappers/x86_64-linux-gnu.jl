# SPDX-License-Identifier: Apache-2.0

export libvortex_cuda_ffi, libvortex_ffi

JLLWrappers.@generate_wrapper_header("VortexCUDA")
JLLWrappers.@declare_library_product(libvortex_cuda_ffi, "libvortex_cuda_ffi.so")

# The CPU-compatible name and the CUDA name refer to the same native library.
global libvortex_ffi::String
get_libvortex_ffi_path() = get_libvortex_cuda_ffi_path()

function __init__()
    JLLWrappers.@generate_init_header()
    JLLWrappers.@init_library_product(
        libvortex_cuda_ffi, "lib/libvortex_cuda_ffi.so", RTLD_LAZY | RTLD_LOCAL,
    )
    global libvortex_ffi = libvortex_cuda_ffi
    JLLWrappers.@generate_init_footer()
end
