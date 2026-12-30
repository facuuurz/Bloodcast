Bloodcast 0.2.0 introduces optional local AI to the native Windows and Linux launcher, powered by Ollama and Qwen3.

## What's new

- Chat, translation, summarization, grammar correction, code explanations, writing tools and custom templates in the command palette.
- Local Ollama connection testing, model selection, streamed answers, cancellation and review before sending.
- AI is off by default. Download Ollama and a model separately; no model weights are bundled, and no API key is required.
- Desktop dragging, window position persistence, icon and startup/worker improvements from the main branch.

## Get started with AI

Install [Ollama](https://ollama.com/download) and run `ollama pull qwen3:1.7b`. For fully local use, set `OLLAMA_NO_CLOUD=1` on the Ollama service and restart it. Open Settings → AI, enable local AI, test the connection and select the installed model.

Try `translate to Spanish Good morning` in the palette. Enter reviews the request and Enter again sends it. See [AI setup](https://github.com/facuuurz/Bloodcast/blob/main/docs/AI.md), [Windows guide in Spanish](https://github.com/facuuurz/Bloodcast/blob/main/docs/AI-WINDOWS-ES.md) and [AI security](https://github.com/facuuurz/Bloodcast/blob/main/docs/AI-SECURITY.md).

## Installation

**Windows 10 and 11:** unpack the zip and run `bloodcast.exe`. It starts hidden, so press **Alt+Space**.

Windows shows "Windows protected your PC" because the program is not signed and few people have downloaded it yet. Check the download first, as described below. If it matches, choose **More info** and then **Run anyway**.

**Linux with X11:** unpack the archive and run `./bloodcast`. It needs a Vulkan driver and glibc 2.38 or newer. The archive includes an icon and a menu entry, and the [README](https://github.com/facuuurz/Bloodcast#on-linux) says how to install them.

**Check your download** against `SHA256SUMS.txt`, one of the files below. On Windows, `Get-FileHash` in PowerShell prints the number to compare:

```powershell
Get-FileHash .\bloodcast-0.2.0-windows-x86_64.zip
```

On Linux, `sha256sum --check --ignore-missing SHA256SUMS.txt` compares it for you.

[Code signing policy](https://github.com/facuuurz/Bloodcast/blob/main/docs/CODE_SIGNING.md) and [privacy policy](https://github.com/facuuurz/Bloodcast/blob/main/docs/PRIVACY.md).

Known gaps are in [LIMITATIONS.md](https://github.com/facuuurz/Bloodcast/blob/main/docs/LIMITATIONS.md).
