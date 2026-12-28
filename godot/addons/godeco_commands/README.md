# Godeco Commands

Godeco Commands is a UI-agnostic command framework for Godot 4.8.
It provides typed command arguments, independent commanders, structured results, and fuzzy suggestions.

The addon is installed at `addons/godeco_commands`.

## Installation

Copy `addons/godeco_commands` into the project. No plugin or autoload is required. The addon entry provides metadata only.
Its editor toggle has no effect on the command framework.

## Configuration

Pass a `GodecoCommandsConfig` resource when creating a commander, or omit it to use a new default config.
There is no project-wide config setting. The config has:

- `input_prefix: String = ""`
- `command_paths: Array[String]`
- `true_tokens: PackedStringArray`
- `false_tokens: PackedStringArray`

`input_prefix` is empty by default. Each commander automatically scans its configured `command_paths` on creation.
Set `command_paths` to an empty array for an empty commander, or use `register_from_directory()` to add another directory later.
Discovery failures are reported.

The default paths include both bundled production and development directories.
Development command scripts are not automatically disabled in release builds; configure production-only paths or exclude the development directory when exporting.

Boolean arguments accept case-insensitive tokens from `true_tokens` and `false_tokens`.

## Commanders

`GodecoCommander` manages optional shared named commanders:

- `new_global(id, config_optional) -> GodecoCommander`
- `get_global(id) -> GodecoCommander`
- `remove_global(id) -> Error`

The global registry starts empty. Empty, whitespace-only, and duplicate IDs fail with an error.
Global commanders stay registered until explicitly removed or invalidated.

```gdscript
func _ready() -> void:
	var config := GodecoCommandsConfig.new()
	config.input_prefix = "/"

	var chat_context: GodecoCommander = GodecoCommander.new_global(&"chat", config)
	if chat_context == null:
		push_error("Could not create the chat command context.")
		return
```

Create a local commander without registering it globally:

```gdscript
func _ready() -> void:
	var config := GodecoCommandsConfig.new()
	config.input_prefix = "!"

	var context := GodecoCommander.new(config)
```

The default constructor creates a standalone commander with a default `GodecoCommandsConfig`:

```gdscript
var context := GodecoCommander.new()
```

Standalone commanders also discover their configured command scripts when created.

Each commander provides:

- `register_command(command) -> Error`
- `remove_command(name) -> Error`
- `execute(input, data_optional) -> GodecoCommandResult`
- `is_command(input) -> bool`
- `get_config() -> GodecoCommandsConfig`
- `get_command(name) -> GodecoCommand`
- `get_commands() -> Array[GodecoCommand]`
- `register_from_directory(path) -> Error`

Commands remain registered until explicitly removed. If a callback belongs to a node, remove its command in `_exit_tree()` when appropriate.
Executing a command whose callback target has been freed returns an error.
Removing a global commander invalidates existing commander and registry handles.
Commanders use the supplied config resource directly, so sharing a config also shares later changes to its properties.

`GodecoCommandCall` contains parsed arguments and the data supplied to `execute()`.

`invocation.commander` points to the standalone or named `GodecoCommander` that originated the invocation.
`invocation.data` contains the caller-supplied data passed to `execute()`.

## Prefix behavior

The prefix must occur exactly at the beginning of input.

- `execute()` requires a prefix when `input_prefix` is configured and returns an error result if it is missing.
- `is_command()` returns false when a configured prefix is absent, and true when it is present.
- Input containing only the prefix, such as `/`, is a command error.
- Prefix matching is exact; `//help` is not normalized to `/help`.
- Without a prefix, empty and blank input are not commands.

## Command definitions

`GodecoCommand` is a concrete definition. Its callback accepts a `GodecoCommandCall` and may return a `GodecoCommandResult` or `null`:

```gdscript
func(context: GodecoCommandCall) -> GodecoCommandResult
```

Callbacks must complete synchronously.
Changing a registered command's name, aliases, callback, or argument names, types, optionality, variadic flags, defaults, or choices removes the command on its next lookup.
To update those properties, remove the command before editing and register it again.

Register commands inside a function or lifecycle callback, not at the top level of a script:

```gdscript
func _ready() -> void:
	var context: GodecoCommander = GodecoCommander.new_global(&"game")
	if context == null:
		push_error("Could not create the game command context.")
		return

	var echo := GodecoCommand.new(&"echo")
	echo.set_description("Prints a message.")
	echo.add_argument(GodecoCommandArgument.new(&"message", GodecoCommandStringType.new()))
	echo.set_callback(_echo)

	var error: Error = context.register_command(echo)
	if error != OK:
		push_error("Could not register echo: %s" % error_string(error))

func _echo(invocation: GodecoCommandCall) -> GodecoCommandResult:
	var message: String = String(invocation.get_arg(&"message", ""))
	return GodecoCommandResult.new(message)
```

Removing a command is explicit:

```gdscript
func _unregister_echo() -> void:
	var context: GodecoCommander = GodecoCommander.get_global(&"game")
	if context == null:
		return
	var error: Error = context.remove_command(&"echo")
	if error != OK:
		push_error("Could not remove echo: %s" % error_string(error))
```

Argument setters are chainable. `set_choices()` restricts and suggests values.
`set_suggestions()` and `set_suggestion_provider()` provide non-restricting hints.
`GodecoCommandArgument.new(name)` defaults to string input. Pass a type converter as the second argument for typed input.
`set_optional()` supplies the converter default unless a fallback is provided.
`set_variadic()` collects remaining tokens and must be the final argument.

An optional argument with choices needs an explicit fallback that is a valid choice, or the type default must also be allowed by `set_choices()`; otherwise execution reports an error instead of continuing with an invalid value.

Vector and other values containing spaces should be quoted. For example, a Vector3 argument accepts `"(1, 2, 3)"` as one token.
Unterminated quotes produce an execution error.

Built-in converters include bool, int, float, string, StringName, Vector2, Vector2i, Vector3, Vector3i, Vector4, Vector4i, and Color.
Custom converters extend `GodecoCommandType` and implement `parse_token()`, `get_type_name()`, and `get_default_value()`.

## Chat example

Use `is_command()` for chat text so ordinary messages are not executed as commands:

```gdscript
var _chat_context: GodecoCommander

func _ready() -> void:
	var config := GodecoCommandsConfig.new()
	config.input_prefix = "/"

	_chat_context = GodecoCommander.new_global(&"chat", config)
	if _chat_context == null:
		push_error("Could not create the chat command context.")
		return

	var echo := GodecoCommand.new(&"echo")
	echo.add_argument(GodecoCommandArgument.new(&"message", GodecoCommandStringType.new()))
	echo.set_callback(_echo)
	var error: Error = _chat_context.register_command(echo)
	if error != OK:
		push_error("Could not register echo: %s" % error_string(error))

func submit_chat(input: String) -> void:
	if _chat_context == null:
		push_error("Chat command context is unavailable.")
		return

	if not _chat_context.is_command(input):
		send_chat_message(input)
		return
	var result: GodecoCommandResult = _chat_context.execute(input, { "chat_peer": get_instance_id() })
	if not result.is_ok():
		push_error(result.message)
	elif result.has_message():
		append_command_output(result)

func _echo(invocation: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new(String(invocation.get_arg(&"message", "")))
```

For direct invocation, use `execute()`. It always returns a `GodecoCommandResult`:

```gdscript
func execute_chat() -> void:
	var context: GodecoCommander = GodecoCommander.get_global(&"chat")
	if context == null:
		push_error("Chat context is unavailable.")
		return
	var result: GodecoCommandResult = context.execute("/echo Hello")
	if result == null:
		push_error("Command returned no result.")
	elif not result.is_ok():
		push_error(result.message)
```

## Standalone example

```gdscript
func _ready() -> void:
	var config := GodecoCommandsConfig.new()
	config.input_prefix = "!"
	config.command_paths = []

	var context := GodecoCommander.new(config)
	var help_command := GodecoCommand.new(&"help")
	help_command.set_callback(func(_invocation: GodecoCommandCall) -> GodecoCommandResult:
		return GodecoCommandResult.new("Standalone commands")
	)
	var error: Error = context.register_command(help_command)
	if error != OK:
		push_error("Could not register help: %s" % error_string(error))

	var result: GodecoCommandResult = context.execute("!help")
	if not result.is_ok():
		push_error(result.message)
```

## Explicit directory registration

The context method:

```gdscript
func register_commands(context: GodecoCommander) -> void:
	if context == null:
		push_error("Command context is unavailable.")
		return
	var error: Error = context.register_from_directory("res://commands/production")
	if error != OK:
		push_error("Could not register command scripts: %s" % error_string(error))
```

Command scripts extend `RefCounted` and implement `get_commands(commander)`. They need no addon base class.
The commander is supplied so scripts can inspect existing commands when needed:

```gdscript
extends RefCounted

func get_commands(_commander: GodecoCommander) -> Array[GodecoCommand]:
	return [GodecoCommand.new(&"hello").set_callback(_hello)]

func _hello(_call: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new("Hello!")
```

Configured directories are discovered automatically. The commander keeps script instances alive for their callbacks.
When exporting, include dynamically discovered command scripts in the export preset; projects that export selected resources may need an include filter such as `*.gd`.

## Suggestions

Create a required context-bound suggestor:

```gdscript
func _ready() -> void:
	var context: GodecoCommander = GodecoCommander.new_global(&"suggestions")
	if context == null:
		push_error("Could not create the suggestions context.")
		return
	var suggestor := GodecoCommandsSuggestor.new(context)
```

Use `suggestor.get_suggested_commands(query)` for fuzzy-matched definitions and `suggestor.get_suggestions_at(text, position, max_return)` for caret candidates.
Suggestions are prefix-aware and observe commands registered after the suggestor is created.

`get_suggestions_at()` also accepts an optional fifth `data: Dictionary`.
Its data is delivered to dynamic suggestion providers when they receive the invocation context.
The existing fourth argument remains available for requested replacement ranges.

For an input field:

```gdscript
func apply_selection(
	suggestor: GodecoCommandsSuggestor,
	input: LineEdit,
	suggestion: String,
) -> void:
	var edit: GodecoCommandSuggestionEdit = suggestor.apply_suggestion_at(
		input.text,
		suggestion,
		input.caret_column,
	)
	if edit == null:
		push_error("Suggestion could not be applied.")
		return
	input.text = edit.text
	input.caret_column = edit.position
```

## Results and help

`GodecoCommandResult` contains status, message, and rendering format:

```gdscript
GodecoCommandResult.new(
	"message",
	GodecoCommandResult.Status.OK,
	GodecoCommandResult.Format.PLAIN_TEXT,
	{ "saved_id": 42 },
)
```

The format defaults to `GodecoCommandResult.Format.PLAIN_TEXT`. The built-in `help` command returns plain text.

The optional fourth constructor argument is `data: Variant`.
It carries structured callback data without changing the result message or format.

For explicitly rich output, use `GodecoCommandResult.Format.BBCODE`:

```gdscript
GodecoCommandResult.new(
	"[b]Saved[/b]",
	GodecoCommandResult.Status.OK,
	GodecoCommandResult.Format.BBCODE,
)
```

The demo is UI-specific and interprets BBCode only for results marked `BBCODE`. Plain-text results are escaped before RichTextLabel display.
Providers should not rely on implicit rich-text rendering.

## Debug console demo

`addons/godeco_commands/demo/demo-console.tscn` is an example UI, not a required framework dependency. The demo:

- Looks up its exported `context_id` (default `&"console"`) and creates it if missing.
- Uses its optional exported `context_config` when creating a context.
- Registers `clear` for the console.
- Supports history navigation with Up and Down.
- Supports Tab completion.
- Handles result format explicitly.

The demo uses a global context by default; disable `global_context` for a local context.
To share a context, create it before the demo enters the tree. An existing context takes precedence over `context_config`.
The demo removes its own registered `clear` command when it exits.
Define an Input Map action named `console`, or set `input_key_name` to another action, to toggle its visibility.
If the action is missing, the demo reports a warning and can still be shown manually.
This example uses a `GodecoCommandsConfig` resource saved at `res://godeco_commands.config.tres`:

```gdscript title="demo/demo-console.tscn"
const CONFIG: GodecoCommandsConfig = preload("res://godeco_commands.config.tres")
const DEMO: PackedScene = preload("res://addons/godeco_commands/demo/demo-console.tscn")

func _ready() -> void:
	var demo: Node = DEMO.instantiate()
	demo.set("context_config", CONFIG)
	add_child(demo)
```

No convenience action API is included. UI actions and dependencies remain project-owned.

## Command history

`GodecoCommandHistory` is independent of the console UI:

```gdscript
func _ready() -> void:
	var history := GodecoCommandHistory.new(100)
	history.add("help")
	var previous: String = history.previous("")
	var next: String = history.next(previous)
```

The first `previous()` saves the current draft; `next()` restores entries and the draft.
Blank entries are ignored, zero disables storage, and negative limits report an error.
By default, adding a repeated command moves it to the newest position rather than retaining duplicates.
Pass `true` for the `allow_duplicates` constructor argument, as in `GodecoCommandHistory.new(100, true)`, to retain duplicates.

## Migration notes

The public names are:

- Addon path: `addons/godeco_commands`
- Config: `GodecoCommandsConfig`
- Callback invocation: `GodecoCommandCall`
- Suggestor: `GodecoCommandsSuggestor`
- Suggestion edit: `GodecoCommandSuggestionEdit`
- History: `GodecoCommandHistory`
- Context: `GodecoCommander`

Existing Godeco Console callers should migrate explicitly; no convenience action API or legacy no-argument suggestor constructor is included.
Replace `GodecoCommandContext` with `GodecoCommander`, and replace autoload manager calls with its static global-context methods.
Replace `GodecoCommandInvocation` with `GodecoCommandCall`, and replace `submit()` with `is_command()` followed by `execute()`.
Directory scripts no longer extend a provider base class.

## Layout

- `scripts/core/` — commander, registry, executor, command definitions, config, and parsing
- `scripts/helpers/` — suggestions and history
- `scripts/types/` — built-in argument converters and the extensible type base
- `commands/production/` — built-in command scripts
- `commands/dev/` — optional development-only command scripts
- `tests/` — headless probes and command script fixtures

## Testing

From the development project root, run:

```powershell title="tests/run_probes.gd"
godot --headless --path . --editor --quit
godot --headless --path . --script res://addons/godeco_commands/tests/run_probes.gd
godot --headless --path . res://addons/godeco_commands/tests/silent_callback_probe.tscn
godot --headless --path . res://addons/godeco_commands/tests/suggestion_selection_probe.tscn
godot --headless --path . res://addons/godeco_commands/tests/contexts_probe.tscn
godot --headless --path . --script res://addons/godeco_commands/tests/context_suggestor_probe.gd
godot --headless --path . --script res://addons/godeco_commands/tests/multi_context_probe.gd
```
