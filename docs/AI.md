# Bloodcast AI

Bloodcast works without an account, API key or model. Local AI starts off. It uses memory and CPU or GPU separately from the launcher.

## Cloud setup on Windows and Linux

1. Enable AI. Press **Provider** to cycle from Ollama to OpenAI, Anthropic or Google. Switching clears the conversation and model list. Each provider remembers its own model. Switching alone contacts nobody.
2. Create an API key with the [OpenAI platform](https://platform.openai.com/api-keys), [Claude Console](https://platform.claude.com/) or [Google AI Studio](https://aistudio.google.com/apikey). Check billing and limits separately from any chat subscription.
3. Open **Set / Replace API Key** or **Use Temporary Key**. Copy only the key, return and select the confirmation row. Import removes matching Bloodcast clipboard entries, including pins. Clear your system clipboard and other clipboard histories. Never put keys in the search field or settings file.
4. Check the status. Persistent storage uses Windows Credential Manager or Linux Secret Service via libsecret. When unavailable, the replacement is temporary. A previous saved key can return after quitting. **Delete API Key** clears the override and requests removal from the vault. Verify unsuccessful removals in the system key manager. Revoke compromised keys at the provider.
5. **Test Connection / Refresh Models** sends authentication to list models. Select **Select Model**, filter by typing and choose an entry. A listed model may still reject generation because of account, region or endpoint restrictions. Adjust output budget and timeout. Reasoning may consume part of the budget.
6. Open Bloodcast AI and use any action below. Read the destination and cost notice, then confirm with Enter or cancel with Escape. A retry requires a new confirmation and can incur another charge. Stopping delivery cannot undo processing that has already happened.

## First run with Ollama

1. Install [Ollama](https://ollama.com/download) on Windows or Linux. Start the app or run `ollama serve` if no service is running. For local-only operation set `OLLAMA_NO_CLOUD=1` in the environment of the **service** and restart it. See [Ollama FAQ](https://docs.ollama.com/faq).
2. Choose a download yourself. Run `ollama pull qwen3:1.7b` for the default. Other supported tags are `qwen3:0.6b` for less memory, `qwen3:4b-instruct` and `qwen3:8b` for larger machines. See [test coverage](AI-TESTING.md) for real inference checks. The launcher never downloads or starts anything.
3. Press Alt+Space, open Settings → AI and select Enable AI. Run Test Connection. Select Selected Model repeatedly to cycle through verified tags. Open Bloodcast AI.
4. Adjust the target language, token budget, temperature in tenths, context, per-request timeout and Keep Model Loaded. Off requests immediate eviction after generation. On asks for five minutes. Ollama controls residency across clients.
5. Toggle Enable AI again to disable it. Models remain on disk. No Internet is needed for local inference after installation.

## Keyboard

Type `ai` and press Enter for the action picker. Select an action and type or paste. Review Clipboard reads once, shows the text and waits. Inspect it carefully. If warned, Enter hides suspect lines and Ctrl+Enter sends unchanged. Detection can miss secrets.

| Home input | Task |
|---|---|
| `ai Explain Docker simply` or `ask What is a container?` | Chat with at most one previous turn |
| `translate to Spanish Good morning` | Infer the source and specify the destination |
| `summarize We ship Friday. Launch is at noon.` | Brief summary |
| `rewrite Please send the report` | Rephrase |
| `grammar She are happy` | Correct grammar |
| `explain Python: print(len('hello'))` | Explain code |

Enter opens a preview, then Enter sends. During generation Enter stops. On a result Enter copies the response and hides the window. Ctrl+Enter regenerates, Ctrl+P copies the first complete fenced block when available, Ctrl+D starts over. Scroll with arrows, Page Up/Down or the wheel. Type a follow-up while viewing a chat answer. Escape returns to the action list and again to search. Hiding clears the session.

The picker also offers detailed summaries, key points, tasks and beginner explanations. For writing, improve, change tone, shorten, expand, simplify, draft email or generate a commit message from supplied text. Code actions review bugs, suggest improvements, comment, document, explain errors and convert snippets. Include the desired target language in the input. No generated code runs.

## Custom commands

Close Bloodcast and add this property inside the existing `ai` object in settings.json. Keep other keys. Restart and select the template in the picker.

```json
"templates": [
  {"name":"Professional Email","prompt":"Rewrite {{input}} as a professional email."}
]
```

The marker refers to the separately supplied user message. Other variables are literal. Do not put secrets in settings. See [security](AI-SECURITY.md), [troubleshooting](AI-TROUBLESHOOTING.md), [testing](AI-TESTING.md) and [performance](AI-BENCHMARKS.md).
