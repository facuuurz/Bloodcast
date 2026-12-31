# Local AI trust boundaries

The client uses literal IPv4 loopback on port 11434. No proxy discovery, redirects, DNS, general-purpose requests or cloud fallback. Test Connection uses version, running models, tags and show. Every chat rechecks tags and show before sending text. It requires a supported name, plausible size, digest syntax, local GGUF metadata, Qwen3 architecture and completion capability. Cloud attributes or missing evidence block submission.

Trust the local machine and daemon. Metadata is self-reported. A malicious local process could impersonate the service or swap models. Digest syntax alone cannot attest content. Use official packages and [disable Ollama cloud features](https://docs.ollama.com/faq). The launcher cannot enforce the daemon's outbound policy or logging.

Following [OWASP guidance](https://genai.owasp.org/llmrisk/llm01-prompt-injection/), instructions and data use separate roles. The decisive control is that replies can only become text. No tool calls, link navigation, shell, file writes or extension capabilities are derived from them. A malicious document can still distort the answer. Inspect output before copying it.

* The UI accepts up to 8,192 bytes. The worker separately bounds input, system message, history, context, generation, timeout, headers, HTTP body (2 MiB), NDJSON line and cumulative content (64 KiB each), and frames (4,096). One worker serializes generation. No system-wide cap is imposed on Ollama.
* No transcript or prompt logging in Bloodcast. A private copy is excluded from the launcher's clipboard history using its last fingerprint. The operating system and other clipboard managers may retain copies. Text copied **before** opening the AI page may already be stored in unencrypted clipboard.json. Clear entries manually, including pins. Secret warnings are heuristic.
* Disabling AI does not disable the unrelated HTTP utility, operating system features or user-approved extensions. The Lua sandbox and its separate restricted HTTP client are unchanged.

## Cloud boundaries

Only deliberate connection tests and confirmed sends use external endpoints. Authorization headers are constructed inside the native bridge. It disables proxy discovery and redirects and relies on WinHTTP or libcurl for certificate and hostname checks. Provider errors are mapped to fixed messages. Stream input is capped at 2 MiB per request, 256 KiB per event and 64 KiB of displayed text. Partial or malformed results fail closed. A generation is never automatically replayed. Retry manually after reviewing the cost.

The launcher trusts the desktop session, OS trust roots, clipboard and installed libraries. Session keys are isolated by provider. Native scratch buffers are cleared after use, but the platform, clipboard and Blood runtime can make copies. Memory-only mode does not protect against malware running as the user. See [privacy](PRIVACY.md).
