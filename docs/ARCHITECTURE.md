# Architecture

About 6,200 lines of Blood, tests included, and no C. Everything outside the program (files, clock, network, processes, the window) is a Blood *service*, so the tests swap each one for a stand-in held in memory.

```
main.blood            the window, the shortcut, the loop, the command line
ui/      view         draws the state. Never changes it: every interaction becomes a Msg
         icons        33 vector icons, drawn as strokes
         theme        Dark, Light and Blood
core/    item         Row, Action and Output: what a command can say
         registry     the command table, and what extensions add to it
         state        turns the open page and the query into rows
         actions      the one place where choosing a row has an effect
         worker       jobs that would stall a frame
         shortcut     parses shortcuts such as ctrl+shift+space
tools/   calc, units, dates, color, codec, pattern        pure functions with tests
files/   index, apps                                      file index and application list
store/   settings                                         JSON files, history, clipboard
ext/     manifest, run                                    extensions
platform/ x11, linux, windows, sysinfo, open, paths       the operating system
```

## One turn of the loop

1. A key, a click or a finished job becomes a `Msg`.
2. `step` changes `State`. A command answers with an `Output`: rows, text, or a hint.
3. `draw` describes the window from `State`. `pkg/ui` lays it out and paints it on the GPU.

A command never draws and never acts. It returns rows whose `Action` is plain data, such as `Copy { text }`. That is why tests can press Enter without a window, and why an extension cannot do anything a row cannot say.

## Threads

The UI thread owns the state and the window. Three workers take jobs from two queues. Two workers serve your own requests: walking the home folder, listing applications, HTTP, starting programs. The third runs extensions only, with an HTTP client that refuses plain HTTP and private addresses. A slow extension cannot hold up a file search.

Every slow request carries a number. When its answer arrives and you have already moved on, it is dropped.

## Staying asleep

* On X11 the window system reports the shortcut and every copy, so nothing polls.
* On Windows the shortcut is a message. The clipboard has a counter that is compared 2.5 times a second without touching the window.
* A hidden window draws nothing. An animation left running in a hidden window never settles, which cost 772 wakes per second before it was found. Now it is 5 or 6, all from `pkg/ui`.
* The file index is built the first time you open a file command, and again when it is over five minutes old.

## The window

The window is 30 points larger than the panel on each side, and that margin is transparent: it holds the shadow the panel draws. Nothing else may draw around it.

* **Windows 11** rounds, outlines and shades every panel that `pkg/ui` opens. `bloodcast.win.plain_frame` turns that off. `pkg/ui` turns it on again when the system colors change, so the loop repeats the call while the window is open.
* **X11 with a compositor.** Two hints say that the margin is only shadow: `_GTK_FRAME_EXTENTS`, which picom's sample settings, GNOME and KDE know, and `_COMPTON_SHADOW`, which picom reads from the frame the window manager adds. Without them picom shades the larger window.
* **X11 without a compositor.** Transparent pixels are black there, so the window is cut to the rounded panel with the Shape extension, and the shadow and the fade are left out. This is decided each time the window opens.

The shadow fades out before the margin ends. A wider one is cut in a straight line that looks like a box.

**Dragging.** The head and the foot report a drag. On Windows the system moves the window, as if it had a title bar. On X11 the window follows the pointer, read through Bloodcast's own connection. The usual request to the window manager, `_NET_WM_MOVERESIZE`, does nothing here: the pressed button belongs to the connection of `pkg/ui`, and the window manager cannot take it over. While dragging, losing the keyboard does not hide the window.

The place is saved when the button is let go. It is used the next time only if the top bar is still on a display. Otherwise the window goes back to the middle.

## The file index

All paths live in one text buffer with a table of offsets, relative to the home folder. A search scores each path without allocating. A match in the file name counts more than one in its folders. The walk is breadth first, skips hidden and generated folders, and stops at 300,000 entries.

## Ranking

Each typed word must match. A word that starts a word of the title counts most, then one that starts a keyword (`ram` finds Memory Usage), then letters scattered through the title. Commands you use often and lately get up to 60 extra points, which halve every three days. Results far below the best one are hidden.

## Files on disk

| System | Settings | Data |
|---|---|---|
| Windows | `%APPDATA%\Bloodcast` | the same folder |
| Linux | `~/.config/bloodcast` | `~/.local/share/bloodcast` |

`settings.json`, `history.json`, `clipboard.json`, `notes.json` and `window.json`, the place of the window, are formatted JSON. They are written through a temporary file, so a crash never leaves half of one. A file that does not parse is renamed to `.bad` and never overwritten. On Linux the folders are created for their owner only. Set `BLOODCAST_HOME` to keep everything in one folder.

## Starting other programs

Programs start from an argument list, never through a shell. `Exec=` lines of desktop entries are split by the rules of their specification. Paths that begin with a dash are refused, so a file name cannot become an option.

## Local inference

A fourth worker blocks on a dedicated channel. Only an explicit test or submission can enqueue a request. The launcher polls events while a request is active and redraws once per batch. The existing search and extension queues are separate.

* `src/ai/session.blood` owns the palette actions, private review, previous turn and serial numbers. A hidden or cancelled session ignores stale replies.
* `src/ai/transport.blood` validates local models and streams UTF-8 NDJSON over Blood's single-hop HTTP client. An active-only watcher checks cancellation every 20 ms. Closing the jobs channel interrupts pending work.
* `src/ai/harness.blood` is a separate test entry point. It cannot be launched through a palette action.
* Only preferences and user-authored templates live under `settings.json` → `ai`. No model text becomes an Action, URL or path.

## Cloud AI

The palette produces one immutable Request per approved send. The worker routes Ollama directly to the original loopback client. Cloud requests use providers.blood for typed JSON, model filtering and byte-oriented SSE framing. cloud.blood owns the capability, cancellation, polling and sanitized error mapping. scripts/cloud.c isolates OS vault and verified HTTPS calls on a native thread. No SDK, executable helper or model weights are bundled.

| Provider | Discovery | Generation | Text event | Completion |
|---|---|---|---|---|
| [OpenAI](https://developers.openai.com/api/docs/guides/streaming-responses) | /v1/models | /v1/responses | response.output_text.delta | response.completed |
| [Anthropic](https://platform.claude.com/docs/en/build-with-claude/streaming) | /v1/models | /v1/messages | content_block_delta | message_stop |
| [Google](https://ai.google.dev/api/generate-content) | /v1beta/models | streamGenerateContent with alt=sse | candidates[0].content.parts | STOP |
| [Ollama](https://docs.ollama.com/api/chat) | /api/tags and /api/show | /api/chat | message.content | done |

To add a provider, give it an isolated vault target, fixed host and authentication scheme, an explicit settings slot, model validation, body encoder, terminal event and adversarial fixtures. Never use a user-supplied URL for credentials.
