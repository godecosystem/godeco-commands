---
title: Chat
description: A chat box that sends normal messages and runs slash commands.
---

## Try the chat box

Type a message and press `Enter`, or try `/help` and `/roll 20`. Press `Tab` to accept the first suggestion, and `Up` or `Down` to bring back earlier input.

<!-- godeco:example -->
[Chat box](../../godot/addons/godeco_commands/examples/chat/chat_example.tscn)

## Add it to your game

1. In the **FileSystem** dock, open `addons/godeco_commands/examples/chat/`.
2. Drag `chat.tscn` into your scene.
3. Attach a script to your scene's root node to add commands and receive messages:

```gdscript
@onready var chat: PanelContainer = $Chat

func _ready() -> void:
	var wave := GodecoCommand.new(&"wave").set_callback(_wave)
	chat.commander.register_command(wave)
	chat.message_sent.connect(_on_message_sent)

func _wave(_call: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new("You wave.")

func _on_message_sent(text: String) -> void:
	# Send the message to other players here.
	print(text)
```

The chat box uses your project's theme.

| Inspector property | Default | Purpose |
| --- | --- | --- |
| `config` | `chat_config.tres` | Command settings, including the `/` prefix |
| `player_name` | `"You"` | Name shown before your messages |
| `error_color` | Red | Text color for failed commands |

## Chat vs. commands

To build your own chat box, create a `GodecoCommandsConfig` resource at `res://chat_commands.tres` and set **Input Prefix** to `/` in the Inspector, as described in [Configuration](../advanced/configuration.md). This lets players type normal chat alongside slash commands:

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

## Related guides

- [Sharing Commanders](../integration/sharing.md): share one commander across scenes without an autoload.
- [Autocomplete](../integration/autocomplete.md): show suggestions and replace text at the caret in a `LineEdit`.
- [Command History](../integration/history.md): cycle through previous commands with `Up` and `Down`.
