Bloodcast 0.3.0 adds optional cloud AI to the native Windows and Linux launcher.

## What's new

- Use your own OpenAI, Anthropic or Google API key for any existing AI action. Cloud usage can cost money. Review each external send, including retries.
- Select a provider and model, refresh the model list, adjust output budget and timeout, and stop a streamed reply.
- Save keys in the operating system vault or keep them in memory. Remove saved keys before uninstalling.
- AI starts disabled on new installs. Existing local preferences default to Ollama. Local Qwen3 still works without cloud credentials.

## Get started with AI

Install [Ollama](https://ollama.com/download) and run `ollama pull qwen3:1.7b`. For fully local use, set `OLLAMA_NO_CLOUD=1` on the Ollama service and restart it. Open Settings → AI, enable local AI, test the connection and select the installed model.

Try `translate to Spanish Good morning` in the palette. Enter reviews the request and Enter again sends it. See [AI setup](https://github.com/facuuurz/Bloodcast/blob/main/docs/AI.md), [Windows guide in Spanish](https://github.com/facuuurz/Bloodcast/blob/main/docs/AI-WINDOWS-ES.md) and [AI security](https://github.com/facuuurz/Bloodcast/blob/main/docs/AI-SECURITY.md).

## Installation

**Windows 10 and 11:** unpack the zip and run `bloodcast.exe`. It starts hidden, so press **Alt+Space**.

Windows shows "Windows protected your PC" because the program is not signed and few people have downloaded it yet. Check the download first, as described below. If it matches, choose **More info** and then **Run anyway**.

**Linux with X11:** unpack the archive and run `./bloodcast`. It needs system libcurl 4, a Vulkan driver and glibc 2.38 or newer. The archive includes an icon and a menu entry, and the [README](https://github.com/facuuurz/Bloodcast#on-linux) says how to install them.

**Check your download** against `SHA256SUMS.txt`, one of the files below. On Windows, `Get-FileHash` in PowerShell prints the number to compare:

```powershell
Get-FileHash .\bloodcast-0.3.0-windows-x86_64.zip
```

On Linux, `sha256sum --check --ignore-missing SHA256SUMS.txt` compares it for you.

[Code signing policy](https://github.com/facuuurz/Bloodcast/blob/main/docs/CODE_SIGNING.md) and [privacy policy](https://github.com/facuuurz/Bloodcast/blob/main/docs/PRIVACY.md).

Known gaps are in [LIMITATIONS.md](https://github.com/facuuurz/Bloodcast/blob/main/docs/LIMITATIONS.md).
