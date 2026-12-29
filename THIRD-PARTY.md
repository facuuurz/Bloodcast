# Third party software

| Part | License | Used for |
|---|---|---|
| [Blood](https://github.com/anomalyco/blood) standard library and packages `ui`, `ui.app`, `motion`, `fuzzy`, `regex`, `lua`, `http` and what they need | MIT | Linked into the program |
| [wgpu-native](https://github.com/gfx-rs/wgpu-native) v29 | MIT or Apache 2.0 | Vulkan rendering on Linux, as a separate library |

The Windows program links only system libraries. The Linux program also uses the system's X11, FreeType, HarfBuzz and Fontconfig libraries.
