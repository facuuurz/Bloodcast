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
