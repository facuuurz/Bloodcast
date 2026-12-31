# Third party software

Bloodcast itself is under the [MIT License](LICENSE). It is built on the software below, whose full license texts are in the [licenses](licenses) folder and in every download.

| Part | License | Used for |
|---|---|---|
| [Blood](https://github.com/anomalyco/blood) standard library and packages `ui`, `ui.app`, `motion`, `fuzzy`, `regex`, `lua`, `http`, `image`, `svg` and what they need | [MIT](licenses/blood-LICENSE.txt), with parts [derived from other works](licenses/blood-THIRD-PARTY-NOTICES.md) and [Unicode data](licenses/UNICODE-LICENSE.txt) | Linked into the program |
| [wgpu-native](https://github.com/gfx-rs/wgpu-native) v29 | [MIT](licenses/wgpu-native-LICENSE.txt) or Apache 2.0 | Vulkan rendering on Linux, as a separate library |

The Windows program links only system libraries. The Linux program also uses the system's X11, FreeType, HarfBuzz and Fontconfig libraries.

## Optional local components

[Ollama](https://github.com/ollama/ollama/blob/main/LICENSE) (MIT) runs separately. The [Qwen3 tags](https://ollama.com/library/qwen3) correspond to the upstream [0.6B](https://huggingface.co/Qwen/Qwen3-0.6B), [1.7B](https://huggingface.co/Qwen/Qwen3-1.7B), [4B](https://huggingface.co/Qwen/Qwen3-4B) and [8B](https://huggingface.co/Qwen/Qwen3-8B) models published under Apache 2.0. Bloodcast distributes neither Ollama nor weights. Check the terms of the exact local build before redistributing it.

Linux uses the system [libcurl](https://curl.se/docs/copyright.html) for cloud HTTPS and optionally [libsecret](https://gnome.pages.gitlab.gnome.org/libsecret/) for Secret Service. Neither is redistributed. Windows uses WinHTTP and Credential Manager. Third-party API terms and fees apply when using a cloud provider.
