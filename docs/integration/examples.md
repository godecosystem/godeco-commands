---
title: Examples
description: Practical examples for chat commands and the included demo console.
---

## Connect to your UI

Use these examples when hooking Godeco Commands into your game's chat box or developer console. For dedicated guides on individual UI features, see:

- [Sharing Commanders](./sharing.md) — share one commander across scenes without an autoload.
- [Autocomplete](./autocomplete.md) — show suggestions and replace text at the caret in a `LineEdit`.
- [Command History](./history.md) — cycle through previous commands with `Up` and `Down`.

## Chat vs. commands

Create a `GodecoCommandsConfig` resource at `res://chat_commands.tres` and set **Input Prefix** to `/` in the Inspector, as described in [Configuration](../advanced/configuration.md). This lets players type normal chat alongside slash commands:

```gdscript
const CHAT_CONFIG: GodecoCommandsConfig = preload("res://chat_commands.tres")

var chat_commander := GodecoCommander.new(CHAT_CONFIG)
```

Check `is_command()` before calling `execute()` so ordinary chat text is sent as a regular message:

```gdscript
func submit_chat(input: String) -> void:
	if not chat_commander.is_command(input):
		send_chat_message(input)
		return

	var result: GodecoCommandResult = chat_commander.execute(
		input,
		{ "chat_peer": get_instance_id() },
	)
	if not result.is_ok():
		push_error(result.message)
	elif result.has_message():
		append_command_output(result)
```

The prefix must appear at the very start of the input. `is_command()` returns `false` for normal text or when the prefix appears later in the message. Typing only the prefix (such as `"/"`) or leaving a quote unclosed returns an error result.

When `input_prefix` is empty (`""`), `is_command()` returns `true` for any nonblank text and `false` for empty or whitespace-only text.

## Demo console

`addons/godeco_commands/demo/demo-console.tscn` is an optional sample console you can drop into a scene to test commands or use as a reference. It registers a `clear` command, supports Up/Down history and Tab completion, escapes plain text, and renders BBCode only for `Format.BBCODE` results.

| Inspector property | Default | Purpose |
| --- | --- | --- |
| `context_id` | `&"console"` | Global commander ID used when `global_context` is `true` |
| `context_config` | `null` | Optional `GodecoCommandsConfig` used if the demo creates a new commander |
| `global_context` | `true` | Set to `false` to give the demo its own local commander |
| `input_key_name` | `&"console"` | Input Map action name that shows or hides the console |

If a shared commander with `context_id` already exists before the demo enters the scene tree, the demo reuses it instead of applying `context_config`.

> [!TIP]
> Add an Input Map action named `console` (or set `input_key_name` to an existing action) to toggle the demo with a key. If the action is missing, the demo logs a warning and can still be shown or hidden from code.
