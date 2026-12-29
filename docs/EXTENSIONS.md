# Writing extensions

An extension is a folder with two files. Put it in the `extensions` folder that **Manage Extensions, Open Extensions Folder** shows, then choose **Reload Extensions**.

```
hello/
  manifest.json
  main.lua
```

`manifest.json`

```json
{
  "id": "hello",
  "title": "Hello",
  "description": "Greets someone.",
  "author": "You",
  "version": "1.0.0",
  "permissions": [],
  "commands": [
    {
      "id": "greet",
      "title": "Greet Someone",
      "keywords": "welcome",
      "arguments": [{ "name": "name", "placeholder": "their name" }]
    }
  ]
}
```

`main.lua`

```lua
function greet(name)
  return { items = {
    { title = "Hello, " .. name, subtitle = "Informal" },
    { title = "Good morning, " .. name, subtitle = "Formal" },
  } }
end
```

Check it before you load it:

```
bloodcast check path/to/hello
```

## Manifest

| Field | Meaning |
|---|---|
| `id` | Lowercase letters, digits and dashes. Must match the folder name |
| `title`, `description`, `author`, `version` | Shown when managing extensions |
| `permissions` | Everything the extension may reach. See below |
| `commands` | At least one |

Each command has an `id`, a `title`, and optionally `keywords`, `arguments` and `function`. Without `function`, the Lua function has the command's id with underscores: `search-repos` calls `search_repos`.

Arguments are typed after opening the command, separated by spaces. Quotes keep words together, and the last argument takes the rest of the line. An argument with `"required": false` arrives as an empty string when it is missing. Every argument is a string.

## What a command returns

| Return | Shown as |
|---|---|
| A string or number | A page of text. Enter copies it |
| `{ items = { ... } }`, or a plain list | Rows |
| `{ text = "..." }` | Text, together with `items` when both are present |
| `{ hint = "..." }` | A quiet message |
| Any other table | One row per field, with the field name beside its value |

A row is a string, or a table with `title`, `subtitle`, `tag` (on the right), `copy` (what Enter copies, the title by default) and `open` (a web address, needs the `open` permission).

## Functions

| Function | Needs | Returns |
|---|---|---|
| `clipboard_read()` | `clipboard.read` | The newest clipboard entry |
| `http_get(url)` | `net:<host>` | Body and status. HTTPS only, 10 seconds, 2 MB |
| `read_file(path)` | `files.read:<folder>` | The text of a file up to 2 MB. `~/` works |
| `now()` | nothing | Seconds since 1970 |
| `json_decode(text)` | nothing | A Lua value |
| `url_encode(text)` | nothing | Text safe inside an address |

The language is Lua 5.1 with `string`, `table`, `math` and `bit`. There is no `io`, `os`, `require`, `load` or `debug`, and no coroutines.

## Permissions

| Permission | Allows |
|---|---|
| `clipboard.read` | Reading the newest clipboard entry |
| `open` | Offering `http` and `https` links that Enter opens |
| `net:api.example.com` | `http_get` to that exact host. Wildcards are refused |
| `files.read:~/Notes` | `read_file` inside that folder. Links that lead out of it are followed first and then refused |

An extension is disabled until you enable it. If it asks for permissions, Bloodcast shows what each one means and waits. An unknown permission makes the manifest invalid. When an update asks for more than you approved, it is disabled until you approve again.

## How the limits hold

Scripts run in `pkg/lua`, an interpreter written in Blood that has no access to anything by itself. The six functions above are the only way out, and each one checks the approved permissions before it acts. A run may use 20 million steps and 32 MB. Passing either limit ends that run and shows a message.

This covers what a script can reach. It does not judge what it does with it: an extension with `clipboard.read` and `net:example.com` can send what you copied to that host. Read the two permissions together before you allow them.

The tests that try to break these rules are at the end of [`src/ext/run.blood`](../src/ext/run.blood).
