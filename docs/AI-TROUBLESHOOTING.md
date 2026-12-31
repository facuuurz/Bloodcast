# Troubleshooting

| Symptom | Check |
|---|---|
| Unavailable | Run `ollama --version` and `ollama list`. Start the local service if installed. Keep it on 127.0.0.1:11434. |
| Connected but no eligible model | Run `ollama show qwen3:1.7b`. Install an official supported tag explicitly and test again. Cloud aliases and incomplete metadata are refused. |
| Wrong tag selected | Run Test Connection and cycle Selected Model. The application never silently substitutes another model. |
| Timeout or interrupted answer | Check free memory and `ollama ps`. Reduce context and response length or choose 0.6B. Retry after the previous request stops. |
| Inaccurate answer | Try a larger local model and delimit code with backticks. Check the result before using it. |
| Slow first answer | The model loads on demand. Keep Model Loaded can reduce warm-up time at the expense of memory. |
| Return to ordinary search | Use Escape twice from the response. Disable local AI under Settings → AI. |

If a model requires thinking despite think=false, use `ollama pull qwen3:4b-instruct` or select a compatible 1.7B tag. Test the connection again. The original model is left intact.

## Cloud

- A session-only message means the key expires when Bloodcast quits. Unlock the Linux keyring or check Credential Manager and replace the key again to persist it.
- For 401 or 403, check the project, key and model permissions. For 429 check usage and billing, then wait before retrying. A 400 can also indicate an invalid Google key or incompatible model.
- For interrupted answers, check the certificate chain and network, try a larger output budget and retry manually. The native cloud transports use direct HTTPS without proxy discovery. No prompt is rerouted.
