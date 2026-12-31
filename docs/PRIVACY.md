# Privacy policy

This program will not transfer any information to other networked systems unless specifically requested by the user or the person installing or operating it.

Bloodcast has no account, no telemetry, no advertising and no update check. Its authors receive nothing from it.

## When it uses the network

| You do this | It contacts | It sends |
|---|---|---|
| Test a cloud connection | Selected API host below | API credential and model-list request |
| Confirm a cloud send or retry | Selected API host below | Credential, model, instructions including any custom template, reviewed text, output budget and up to one previous chat turn |
| Enable local AI and submit a reviewed request | The local Ollama server on 127.0.0.1:11434 | The prompt and relevant previous turn |
| Run **Send HTTP Request** | The address you typed | The request you typed |
| Run a command of an extension that you enabled and gave a `net:` permission | Only the host named in that permission | What the extension puts in the address, usually what you typed |

Cloud hosts are `api.openai.com`, `api.anthropic.com` and `generativelanguage.googleapis.com`. The selected provider can see your IP address and process data under its own retention and billing terms. OpenAI requests specify `store: false`. This does not guarantee zero retention. Never send information you lack permission to share.

Extensions are off until you enable them, and each asks for its permissions first. The included GitHub extension sends the words you search for to `api.github.com`, where [GitHub's privacy statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement) applies. To stop it, open **Extensions** and disable it.

An extension that may read the clipboard and also use the network could send what you copied. Read both permissions together before you allow them.

Links and files open in your own browser and programs, which have their own policies.

## What it keeps on your computer

Settings, command and search history, notes, the place of the window, and the text you copy, up to the limit in Settings. All of it is in plain files that are not encrypted. The text you copy can include passwords, because Bloodcast cannot tell them apart. Delete an entry with Ctrl+D, or everything with **Clear Clipboard History** in Settings.

| System | Folders |
|---|---|
| Windows | `%APPDATA%\Bloodcast` |
| Linux | `~/.config/bloodcast` and `~/.local/share/bloodcast` |

API keys are separate from these files. They use the current user’s Windows Credential Manager or Linux Secret Service, or process memory until exit. Import reads the clipboard on confirmation and removes matching Bloodcast records. Copies made earlier, backups, other clipboard tools, crash dumps and swap can retain data. Delete saved credentials separately before uninstalling.

AI is disabled by default. Bloodcast never stores AI conversation text in its settings or search history. Ollama is installed separately and has its own configuration and logging. Copied text can be retained by other clipboard tools. See [AI security](AI-SECURITY.md).

File search reads the names in your home folder and keeps the list in memory only.

## What it changes in the system

Saving a key creates a user credential. You can also enable **Start With the System**. That adds one entry for your user, and turning it off removes it. The README says how to [remove everything](../README.md#uninstall).

Changes to this page are in its [history](https://github.com/facuuurz/Bloodcast/commits/main/docs/PRIVACY.md).
