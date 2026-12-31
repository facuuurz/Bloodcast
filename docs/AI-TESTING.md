# AI verification

Use Blood 0.0.26 and the [platform dependencies](BUILDING.md). Run from the checkout.

```sh
blood check
blood test
blood build bloodcast.main -o bloodcast
bash scripts/linux-smoke.sh ./bloodcast
blood build bloodcast.ai.harness.main -o ai-harness
python3 scripts/ai-integration.py ./ai-harness
```

For Windows use .exe output names, Python and `pwsh -File scripts/windows-smoke.ps1`. Use a disposable desktop for smoke tests. The mock suite requires free TCP port 11434. It does not stop an existing Ollama. It starts a loopback fixture server and exercises a compiled client with blocked proxy settings. Coverage includes invalid model metadata, missing models, redirects, HTTP errors, split UTF-8, malformed and interrupted responses, timeout, restart, 100 serial requests and 50 cancellations. No weights are required.

## Optional real inference

Use an isolated Ollama service and the desired local model. These commands submit synthetic prompts only.

```sh
python3 scripts/ai-integration.py ./ai-harness --real
python3 scripts/ai-integration.py ./ai-harness --real --model qwen3:1.7b
```

The second command uses a smaller 1024-token context. The Linux dispatch input `real_ai` explicitly opts into downloading Ollama and the 0.6B model on the runner. The model tests use simple relevance checks for translation both ways, summarization, grammar, code, cancellation and context recovery. They cannot certify factual accuracy. A previous 0.6B trial misread a control suffix as division and another gave a wrong capital. Check answers manually.

## Desktop and privacy checks

With a fresh BLOODCAST_HOME, start without Ollama. Confirm ordinary search, calculator, files, clipboard, shortcuts and extensions work. Enable local AI, test the connection and cycle to a verified model. Submit synthetic text, stop with Enter while streaming, then immediately submit another request. Confirm no old text appears. Try an input containing a synthetic password, inspect the masked result, then check history.json, settings.json and clipboard.json for unwanted persistence. The existing clipboard watcher can record text copied outside the AI page.

The initial feature run passed [Windows](https://github.com/facuuurz/Bloodcast/actions/runs/52606351263) and [Linux](https://github.com/facuuurz/Bloodcast/actions/runs/52606351243), including desktop smoke and simulated inference. The optional service was exercised separately on Linux. A local adapted desktop smoke failed the Unix-socket toggle in a sandbox where Unix sockets were unavailable. The unmodified Linux runner passed. No equivalent Windows real-model run, long-duration leak test or physically disconnected network test was performed.

The real harness also accepts `--model qwen3:4b` or `--model qwen3:8b` using 1024 context. Five additional fixtures use the actual launcher prompt formatter to test explicit Spanish and Portuguese translation, arithmetic code explanation, a shipping summary and a factual question. They supplement the original seven. A relevance failure still fails the run after all fixtures have been evaluated.

Windows can run an optional real-model test on the existing disposable runner via the real_ai dispatch input or a push containing [real-windows] in the head commit message on feature/bloodcast-ai. The script verifies the official standalone archive and model before inference. This never downloads anything on a launcher user's machine.

Use `--model qwen3:4b-instruct` for the instruction-tuned 4B variant. On the December 2026 qwen3:4b manifest (359d7dd4bcda), the last assistant turn starts with an unconditional reasoning prefill. A two-word translation contained the expected words yet exhausted the output budget with 669 characters instead of a usable answer. The launcher excludes templates with this pattern. The simulated forced_thinking case checks that no chat is sent. Relevance matches alone can be false positives.

## v0.3 cloud verification

Run `python3 scripts/cloud-test.py --blood` on the Ubuntu build image. The script starts a TLS server on an ephemeral loopback port and rewrites only a private temporary build to trust its generated certificate and connect there. It exercises the compiled Blood worker, request bodies, model discovery, Unicode SSE and cancellation for three simulated services. The native bridge tests additionally cover untrusted certificates, redirects, status errors, timeouts, truncation, isolation, memory-only fallback and 100 sequential requests. Neither a fixture response nor throughput on loopback demonstrates real inference performance.

Run `python scripts/check-vault.py` on a disposable Windows desktop or follow the isolated D-Bus step in the Linux workflow. Read the output to distinguish successful persistence from session-only fallback. The test uses random, disposable targets.

Before publishing, manually verify each provider with a separate authorized test account and a low spending limit. Confirm the account and model, send a harmless translation, stop a long answer, revoke the key, check the denial, then delete it. Repeat on both desktops. Use a fresh profile, check clipboard and settings files, and verify local Qwen3 on a disconnected machine. Never attach keys or raw prompts to a report.

For the Linux integration branch, a commit marked `[offline-ai]` also opts into the real 0.6B run. The verified downloads complete first. A new network namespace then exposes only loopback, and both Ollama and the harness run under the original runner user.
