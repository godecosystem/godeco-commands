---
title: Configuration
description: Configure discovery, prefixes, and Boolean tokens per commander.
---

## Customize a commander

Different parts of your game often need different command rules—for example, a chat box that requires a `/` prefix and only loads player-safe commands, alongside a debug console with no prefix and extra developer tools.

In Godot's **FileSystem** dock, create a `GodecoCommandsConfig` resource and save it as `res://chat_commands.tres`. Select it and set **Input Prefix** to `/` and **Command Paths** to your player-safe command folders in the Inspector. Keep the resource outside the addon folder so updates do not overwrite it.

Pass the saved resource when you create a commander:

```gdscript
const CHAT_CONFIG: GodecoCommandsConfig = preload("res://chat_commands.tres")

var commander := GodecoCommander.new(CHAT_CONFIG)
```

You can also create a config in code with `GodecoCommandsConfig.new()` and set its properties before creating a commander. If you do not pass a config, the commander creates a fresh default. There is no project-wide setting—each commander uses the config passed to it.

## Configuration properties

| Property | Default | What it controls |
| --- | --- | --- |
| `input_prefix` | `""` | Text required at the start of command input |
| `command_paths` | Built-in production and dev folders | Folders (and subfolders) scanned for `.gd` command scripts |
| `true_tokens` | `["true", "yes", "on", "1"]` | Case-insensitive words parsed as `true` |
| `false_tokens` | `["false", "no", "off", "0"]` | Case-insensitive words parsed as `false` |

By default, `command_paths` includes:

- `res://addons/godeco_commands/commands/production`
- `res://addons/godeco_commands/commands/dev`

Clear **Command Paths** in the Inspector to disable automatic folder scanning. Duplicate paths are ignored. Missing folders produce a warning and are skipped; invalid paths and script problems also produce warnings.

> [!TIP]
> Splitting commands into separate folders—such as `res://commands/production` and `res://commands/dev`—makes it easy to include debug commands during development and leave them out of production builds. See [Command Discovery](../integration/discovery.md) for a full example.

## How prefixes work

When `input_prefix` is set (for example, `"/"`), the exact prefix must appear at the very start of the input:

- `execute("/help")` strips the leading `/` and runs `help`.
- `execute("help")` returns an error (`Input is not a command`).
- `execute("//help")` strips only the first `/` and looks for a command named `/help`.
- `execute("/")` returns an error because there is no command name after the prefix.
- Suggestions measure Unicode prefixes by character count, not byte length.

When `input_prefix` is empty (`""`), `execute()` accepts any nonblank input and `is_command()` returns `false` only for empty or whitespace-only text.

## Share a config resource

A commander uses the `GodecoCommandsConfig` resource you pass directly. If multiple commanders share the same config resource, changing a property on that resource updates all of them immediately.

> [!NOTE]
> If you change `input_prefix` while a `GodecoCommandsSuggestor` is active, any previously fetched suggestions become stale. Call `get_suggestions_at()` again before calling `apply_suggestion_at()`.

## Share a commander by ID

When different scenes or scripts need the same commander without adding an autoload, register it under a global ID:

```gdscript
var commander: GodecoCommander = GodecoCommander.new_global(&"game", config)
if commander == null:
	push_error("Could not create the game commander.")
```

- The shared commander list starts empty, and IDs must be non-empty and unique.
- `GodecoCommander.get_global(id)` returns the matching commander, or `null` if it does not exist.
- `GodecoCommander.remove_global(id)` removes the ID and invalidates any existing references to that commander.

For a full multi-scene example with `_exit_tree()` cleanup, see [Sharing Commanders](../integration/sharing.md).
