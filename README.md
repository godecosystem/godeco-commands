# Godeco Commands

This development module contains the [`addons/godeco_commands`](godot/addons/godeco_commands/README.md) addon.
Open `godot/project.godot` in Godot 4.8 to develop and test it.

Godeco Commands is the rebranded Godeco Console addon.

## Implemented API

- Optional static registry for explicitly named commanders; no autoload is required.
- `GodecoCommander.new_global(id, config_optional) -> GodecoCommander`
- `GodecoCommander.get_global(id) -> GodecoCommander`
- `GodecoCommander.remove_global(id) -> Error`
- `GodecoCommander.new(config_optional)` for standalone use
- Command registration, removal, lookup, execution, prefix checking, and directory registration
- `GodecoCommandsConfig.input_prefix`, defaulting to `""`, plus `command_paths`, `true_tokens`, and `false_tokens`
- Context-bound `GodecoCommandsSuggestor.new(context)`
- `GodecoCommandCall` for callback arguments and invocation data
- `GodecoCommandCall.commander` for the originating context and `GodecoCommandCall.data` for caller-supplied data
- `GodecoCommandsSuggestor.get_suggestions_at(..., data)` for dynamic suggestions
- `GodecoCommandResult.Format.PLAIN_TEXT` and `GodecoCommandResult.Format.BBCODE`; plain text is the default.

Commanders automatically discover their configured command directories.
Set `command_paths` to an empty array to start without commands, or use `register_from_directory()` to add another directory.

## Configuration

Pass an optional `GodecoCommandsConfig` resource when creating a commander.
Omitting it creates a fresh default config; there is no project-wide configuration setting.

## Chat and standalone contexts

```gdscript
func submit_chat(chat_context: GodecoCommander, input: String) -> void:
	if chat_context == null:
		push_error("Chat command context is unavailable.")
		return

	if not chat_context.is_command(input):
		send_chat_message(input)
		return
	var result: GodecoCommandResult = chat_context.execute(input, { "chat_peer": get_instance_id() })
	if not result.is_ok():
		push_error(result.message)
```

Create a named context inside a function:

```gdscript
func _ready() -> void:
	var config := GodecoCommandsConfig.new()
	config.input_prefix = "/"
	var context: GodecoCommander = GodecoCommander.new_global(&"chat", config)
	if context == null:
		push_error("Could not create the chat context.")
```

Create a standalone context with no autoload dependency:

```gdscript
func _ready() -> void:
	var context := GodecoCommander.new()
	print(context.execute("help").message)
```

An exact prefix is required at the beginning of command input. `is_command()` identifies prefixed input, and `execute()` returns a result.
Prefix-only input is a command error.

`register_command(command) -> Error` registers a command.
Use `remove_command(name) -> Error` to explicitly remove it, for example when its callback's node exits the scene tree.

Callback invocations expose `invocation.commander` for the context that originated the call and `invocation.data` for the dictionary passed to `execute()`.

`GodecoCommandResult` accepts optional structured data as a fourth constructor argument:

```gdscript
GodecoCommandResult.new(
	"Saved",
	GodecoCommandResult.Status.OK,
	GodecoCommandResult.Format.PLAIN_TEXT,
	{ "id": 42 },
)
```

Optional choices require the fallback or type default to be allowed by `set_choices()`; otherwise execution reports an error.
Quote vector values containing spaces, such as `"(1, 2, 3)"`. Unterminated quotes also produce an execution error.

## Demo and help

The debug-console demo can use a shared `context_id = &"console"` or create a local context with its optional `context_config`.
It registers `clear`; Up/Down use history and Tab applies a suggestion.

Built-in `help` returns plain text.
The demo interprets a result as BBCode only when its format is `GodecoCommandResult.Format.BBCODE`; plain-text output is escaped.
There is no convenience action API.

## Public names

The public names are:

- Addon: `addons/godeco_commands`
- Config: `GodecoCommandsConfig`
- Invocation: `GodecoCommandCall`
- Suggestor: `GodecoCommandsSuggestor`
- Suggestion edit: `GodecoCommandSuggestionEdit`
- History: `GodecoCommandHistory`
- Context: `GodecoCommander`

See the [addon README](godot/addons/godeco_commands/README.md) for complete configuration, examples, result formats, migration notes, and testing instructions.

## Testing

With Godot 4.8 on `PATH`, import the project and run:

```powershell title="godot/addons/godeco_commands/tests/run_probes.gd"
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://addons/godeco_commands/tests/run_probes.gd
godot --headless --path godot res://addons/godeco_commands/tests/contexts_probe.tscn
godot --headless --path godot --script res://addons/godeco_commands/tests/context_suggestor_probe.gd
godot --headless --path godot --script res://addons/godeco_commands/tests/multi_context_probe.gd
godot --headless --path godot res://addons/godeco_commands/tests/silent_callback_probe.tscn
godot --headless --path godot res://addons/godeco_commands/tests/suggestion_selection_probe.tscn
```

## Releases

Run **Prepare release** manually on `main` to test and create a draft release; review and publish it on GitHub.
The first release is `v1.0.0`; later versions follow Conventional Commits, with other changes defaulting to a patch.
The packaged plugin is stamped with the release version without changing the source.
Resolve existing drafts or conflicting tags before preparing another release.
