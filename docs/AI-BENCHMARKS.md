# Local AI measurements

Measured on 29 December 2026, Linux x86-64. Compare the [baseline package](https://github.com/facuuurz/Bloodcast/actions/runs/52460083550) and [first AI package](https://github.com/facuuurz/Bloodcast/actions/runs/52606351243). The baseline has the same src as 5bc2273. These numbers describe those binaries only.

| Metric, AI off | Baseline | 41cfbd3 |
|---|---:|---:|
| Uncompressed executable, bytes | 6,477,064 | 6,721,384 |
| Hidden RSS, KiB | 157,432 | 158,116 |
| Hidden CPU over 5 seconds | 0.0% | 0.0% |
| Warm start to visible window, ms | 143.18 | 129.88 |
| Home clip / sys net / 128*4+2, µs | 17 / 21 / 14 | 17 / 22 / 14 |
| Files main / read me / extension md guide, µs | 80 / 137 / 94 | 80 / 136 / 94 |

Run both packages in the same 920×620 Xvfb and Openbox desktop with Mesa software rendering, LP_NUM_THREADS=3 and a fresh BLOODCAST_HOME. Time process start with --show to an xdotool visible-window search every 5 ms. Discard one cold start and take the median of five. For RSS hide with Escape, wait two seconds and sample VmRSS in /proc/PID/status. CPU is the delta of user and system ticks over five seconds. RSS was taken during other desktop activity. The startup difference is too noisy to claim a speedup. A separate 50-cycle Alt+Space test stayed responsive with opened RSS 158,172 KiB at cycle 10 and 158,500 at cycle 50.

For search, create a temporary HOME/Documents containing 1,000 files named `main read me guide N.md`. Alternate the two binaries with `bench` 21 times, taking the median of their 50-iteration medians. 53 applications were detected. Largest observed slowdown was 1 µs (4.8%) at 1 µs reporting resolution. Measurements are environment-specific.

## Real model, separate processes

Qwen3 0.6B with Keep Model Loaded, 2048 context and a 1024-token long story. RSS in KiB just before sending, one second into generation and two seconds after stopping with Enter.

| Process | Before | Generating | After stop |
|---|---:|---:|---:|
| Bloodcast | 158,320 | 160,660 | 160,756 |
| Ollama | 53,128 | 54,508 | 54,524 |
| Model runner | 813,348 | 816,332 | 816,348 |

The request closed after 1.09 seconds. Resident memory is not expected to vanish immediately and this sample cannot establish leak freedom.

Separate Linux harness runs, Ollama 0.40.26, temperature zero, 128-token limit, retained model. Values are milliseconds to first nonempty text / completion, including metadata checks. One sample per task.

| Task | 0.6B | 1.7B |
|---|---:|---:|
| First translation | 2439 / 2471 | 4934 / 5050 |
| Reverse translation | 86 / 160 | 161 / 332 |
| Summary | 91 / 165 | 300 / 604 |
| Grammar | 59 / 103 | 155 / 283 |
| Explain code | 69 / 1007 | 187 / 2591 |
| Stop after first text | 91 / 100 | 152 / 162 |
| Follow-up | 105 / 127 | 286 / 418 |

The 1.7B runner was killed twice at 4096 context. With OLLAMA_FLASH_ATTENTION=1, OLLAMA_KV_CACHE_TYPE=q8_0 and OLLAMA_CONTEXT_LENGTH=1024 and a 1024-token request it completed. One 0.6B run was interrupted under memory pressure. These are separate successful runs, not averages or controlled comparisons across model sizes. See [test commands](AI-TESTING.md).
