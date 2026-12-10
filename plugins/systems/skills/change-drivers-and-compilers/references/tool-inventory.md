# Tool inventory: conformance suites, shader compilers, canaries, GPU registers, display path, ROM, runtime monitors

Each row is a package this skill draws on, named as Arch Linux packages it (other
distributions rename some); none is assumed installed, so check a launcher with
`command -v` before relying on it. The
`Runs as` column is the actual launcher name, which frequently
differs from the package name -- check this column before
concluding a tool is absent. A parenthesized `Runs as` cell is a note in place of a launcher, such as how the tool is
reached (a library, binding or plugin path to import or load, where its files live, how it is built), why the row
does not apply or the package is to be avoided, or `(unknown)` for a launcher not yet identified.

A row describes a package where it is installed, and the inventory spans more than one host: `command -v LAUNCHER` on
the current host decides presence, and a step that needs an absent launcher reports `not run` with the package name.

| Package | Runs as | Purpose |
|---|---|---|
| amdvlk,amdgpu-pro-oglp | (not applicable; wrong GPU generation) | Modern AMD Vulkan and proprietary OpenGL stacks apply to current AMD GPUs only |
| atomdis-git | `atomdis` | AMD/ATI AtomBIOS bytecode disassembler for Radeon option ROM investigation |
| crucible | (Mesa source tree; avoid the unrelated AUR package) | Mesa Vulkan test suite; build from the Mesa source project only |
| ddcutil | `ddcutil` | DDC/CI monitor capability and EDID-adjacent display control inspection |
| deqp | (source-built VK-GL-CTS) | GLES and Vulkan conformance-style regression tests |
| deqp-runner | `deqp-runner` | Parallel runner and result manager for dEQP or CTS-style test batches |
| drm_info | `drm_info` | DRM and KMS connector, plane, property, format, and modifier inspection |
| edid-decode | `edid-decode` | Decode EDID blobs from monitors, GPUs, KMS, or firmware dumps |
| fluster | `fluster` | Multimedia codec conformance runner, included for broad graphics/media driver validation |
| glmark2 | `glmark2` | OpenGL benchmark and canary workload for comparative draw-path behavior |
| glslang | `glslangValidator` | GLSL and HLSL to SPIR-V compiler frontend |
| gpu-fpu-stress | (source-tree) | A shader workload of one installation for ALU, counter, and trace experiments; substitute your own |
| gpuvis | `gpuvis` | CPU, DRM, and GPU timeline visualization |
| intel-gpu-tools | `intel_gpu_top`, `intel_gpu_frequency`, `amd_hdmi_compliance` | Intel-focused DRM and KMS tests with limited generic helpers |
| kmscube | `kmscube` | Minimal KMS and GBM draw canary for display-stack checks |
| libdrm | `modetest`, `proptest` | DRM modesetting and property inspection helpers |
| mangohud | `mangohud` | Runtime overlay for GPU metrics and benchmark annotation |
| mesa-shader-db-git | (source-tree) | Mesa shader corpus and compiler regression harness |
| mesa-utils | `glxgears`, `glxinfo` | GL renderer, extension, visual, and simple draw-path sanity checks |
| piglit | `piglit` | OpenGL conformance and regression testing, including legacy coverage |
| radeontool | `radeontool` | Low-level legacy Radeon register and BIOS inspection |
| radeontop | `radeontop` | Radeon GPU utilization monitor for runtime canaries and load correlation |
| read-edid | `get-edid`, `parse-edid` | Legacy EDID fetch and parse utility for display-path archaeology |
| rhd_dump,rhd_conntest | (source-tree) | Archived RadeonHD VBIOS dumping and connector testing utilities |
| sccache | `sccache` | Caches compiled rustc artifacts across sessions; wired as rustc-wrapper in one project's cargo configuration |
| shaderc | `glslc` | Shader compiler CLI and library around glslang and SPIR-V tools |
| spirv-cross | `spirv-cross` | SPIR-V reflection and cross-compiler tool |
| spirv-tools | `spirv-as`, `spirv-dis`, `spirv-opt`, `spirv-val` | SPIR-V assembler, disassembler, validator, and optimizer |
| umr-git | `umr` | Explores supported AMD GPU registers and firmware |
| vkmark | `vkmark` | Vulkan benchmark and canary workload |
| vkpeak | `vkpeak` | Vulkan peak-capacity and bandwidth profiler |
| vulkan-tools | `vkcube`, `vulkaninfo` | Vulkan enumeration and sanity-draw utilities |
| waffle | `wflinfo` | Checks GL, EGL, GBM contexts and platform routing |
| yaabe-git | `yaabe` | Parses and edits AMD/ATI AtomBIOS data |
