## Godeco Commands

Use Godeco Commands when you want players or testers to type chat commands, cheat codes, or debug shortcuts in Godot 4.8 without writing text-parsing and argument-checking code yourself. The addon parses the input, runs the matching GDScript function, and returns a structured result while your game stays in control of the UI.

It gives you isolated or shared commanders, typed arguments, structured results, fuzzy autocomplete suggestions, command history, and automatic script folder discovery.

## Install the addon

<!-- godeco:steps -->

1. **Copy the addon folder**

   Copy `addons/godeco_commands` into your project's `addons` directory so it sits at `res://addons/godeco_commands`.

2. **Open your project in Godot 4.8**

   Open or reload your project so Godot registers the addon's classes.

> [!NOTE]
> You do not need to enable the plugin in **Project Settings** or add an autoload. The plugin entry stores metadata only and does not affect command execution.

## Configuration

Create a `GodecoCommandsConfig` resource in Godot's **FileSystem** dock and save it outside the addon folder. Set its properties in the Inspector, then preload it when creating a commander. You can also create a config with `GodecoCommandsConfig.new()`, or omit it to get fresh defaults. There is no project-wide setting.

| Property | Default | Purpose |
| --- | --- | --- |
| `input_prefix: String` | `""` | Text required at the start of command input |
| `command_paths: Array[String]` | Built-in production and dev folders | Folders (and subfolders) scanned for `.gd` command scripts |
| `true_tokens: PackedStringArray` | `["true", "yes", "on", "1"]` | Case-insensitive words parsed as `true` |
| `false_tokens: PackedStringArray` | `["false", "no", "off", "0"]` | Case-insensitive words parsed as `false` |

Each commander scans `command_paths` automatically when created. Clear **Command Paths** to start with no discovered commands, or call `register_from_directory()` later. Missing folders produce a warning and are skipped; invalid paths and other scan failures also produce warnings.

> [!WARNING]
> The default paths include both the bundled production and development folders. Godeco Commands does not automatically disable development command scripts in release builds—set `command_paths` to production folders only or exclude the development folder when exporting.

## Commanders

`GodecoCommander` holds a set of commands and its configuration. You can create a local commander or share one across scripts under an ID:

- `GodecoCommander.new_global(id, config_optional) -> GodecoCommander`
- `GodecoCommander.get_global(id) -> GodecoCommander`
- `GodecoCommander.remove_global(id) -> Error`

The shared list starts empty; empty, whitespace-only, or duplicate IDs report an error. Shared commanders stay available until removed. For this example, save a config at `res://chat_commands.tres` and set **Input Prefix** to `/`.

```gdscript
const CHAT_CONFIG: GodecoCommandsConfig = preload("res://chat_commands.tres")

func _ready() -> void:
	var chat_commander: GodecoCommander = GodecoCommander.new_global(&"chat", CHAT_CONFIG)
	if chat_commander == null:
		push_error("Could not create the chat commander.")
		return
```

Create a local commander instead when only one script needs it:

```gdscript
const CHAT_CONFIG: GodecoCommandsConfig = preload("res://chat_commands.tres")

func _ready() -> void:
	var commander := GodecoCommander.new(CHAT_CONFIG)
```

Or omit the config to use fresh defaults:

```gdscript
var commander := GodecoCommander.new()
```

Each commander provides:

- `register_command(command) -> Error`
- `remove_command(name) -> Error`
- `execute(input, data_optional) -> GodecoCommandResult`
- `is_command(input) -> bool`
- `get_config() -> GodecoCommandsConfig`
- `get_command(name) -> GodecoCommand`
- `get_commands() -> Array[GodecoCommand]`
- `register_from_directory(path) -> Error`

Commanders use the config resource you pass directly, so sharing one config resource means all of those commanders see later property edits.

> [!IMPORTANT]
> If a command's function belongs to a `Node`, remove the command in `_exit_tree()` before the node leaves the scene tree. Calling a command owned by a freed node—or using a commander after `remove_global()`—returns an error.

## Command calls and prefixes

Every command function receives a `GodecoCommandCall` holding the converted arguments, the originating `commander`, and the caller's `data` dictionary from `execute()`.

When `input_prefix` is set, the exact prefix must appear at the start of the input:

- `is_command()` returns `true` when the prefix is present and `false` otherwise.
- `execute()` returns an error if the prefix is missing or if the input contains only the prefix (such as `"/"`).
- Prefix matching is exact—for example, `"//help"` strips only the first `"/"` and looks up `"/help"`.
- With an empty prefix, blank or whitespace-only input is not a command.

## Command definitions and arguments

`GodecoCommand` holds a command name, aliases, arguments, description, and command function. The function accepts one `GodecoCommandCall`, finishes its work before returning, and returns a `GodecoCommandResult` or `null`.

Register commands inside a function such as `_ready()`:

```gdscript
func _ready() -> void:
	var commander: GodecoCommander = GodecoCommander.new_global(&"game")
	if commander == null:
		push_error("Could not create the game commander.")
		return

	var echo := GodecoCommand.new(&"echo")
	echo.set_description("Prints a message.")
	echo.add_argument(GodecoCommandArgument.new(&"message", GodecoCommandStringType.new()))
	echo.set_callback(_echo)

	var error: Error = commander.register_command(echo)
	if error != OK:
		push_error("Could not register echo: %s" % error_string(error))

func _echo(call: GodecoCommandCall) -> GodecoCommandResult:
	var message: String = String(call.get_arg(&"message", ""))
	return GodecoCommandResult.new(message)
```

Remove a command when it is no longer needed:

```gdscript
func _unregister_echo() -> void:
	var commander: GodecoCommander = GodecoCommander.get_global(&"game")
	if commander == null:
		return
	var error: Error = commander.remove_command(&"echo")
	if error != OK:
		push_error("Could not remove echo: %s" % error_string(error))
```

Editing a registered command's definition in place causes the commander to drop it on the next check—to update a command, remove it and register a fresh `GodecoCommand`.

`GodecoCommandArgument.new(name)` defaults to `String` if you omit the type converter. Argument builder methods can be chained:

- `set_choices()` restricts accepted values and suggests them in autocomplete.
- `set_suggestions()` and `set_suggestion_provider()` offer hints without restricting input.
- `set_optional()` uses the converter's default unless you pass a fallback string.
- `set_variadic()` collects all remaining words into an `Array` (must be the last argument).

> [!WARNING]
> For an optional argument with `set_choices()`, its fallback (or converter default) must be one of the allowed choices, or execution returns an error. Wrap values containing spaces—like `Vector3` `"(1, 2, 3)"`—in quotes; unclosed quotes also return an error.

Built-in converters include `bool`, `int`, `float`, `String`, `StringName`, `Vector2`, `Vector2i`, `Vector3`, `Vector3i`, `Vector4`, `Vector4i`, and `Color`. To add your own, extend `GodecoCommandType` and implement `parse_token()`, `get_type_name()`, and `get_default_value()`.

## Chat example

Using the `res://chat_commands.tres` resource created above, check `is_command()` before `execute()` so normal chat lines stay chat messages:

```gdscript
const CHAT_CONFIG: GodecoCommandsConfig = preload("res://chat_commands.tres")

var _chat_commander: GodecoCommander

func _ready() -> void:
	_chat_commander = GodecoCommander.new_global(&"chat", CHAT_CONFIG)
	if _chat_commander == null:
		push_error("Could not create the chat commander.")
		return

	var echo := GodecoCommand.new(&"echo")
	echo.add_argument(GodecoCommandArgument.new(&"message", GodecoCommandStringType.new()))
	echo.set_callback(_echo)
	var error: Error = _chat_commander.register_command(echo)
	if error != OK:
		push_error("Could not register echo: %s" % error_string(error))

func submit_chat(input: String) -> void:
	if _chat_commander == null:
		push_error("Chat commander is unavailable.")
		return

	if not _chat_commander.is_command(input):
		send_chat_message(input)
		return
	var result: GodecoCommandResult = _chat_commander.execute(input, { "chat_peer": get_instance_id() })
	if not result.is_ok():
		push_error(result.message)
	elif result.has_message():
		append_command_output(result)

func _echo(call: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new(String(call.get_arg(&"message", "")))
```

Or run a command directly on a shared commander:

```gdscript
func execute_chat() -> void:
	var commander: GodecoCommander = GodecoCommander.get_global(&"chat")
	if commander == null:
		push_error("Chat commander is unavailable.")
		return
	var result: GodecoCommandResult = commander.execute("/echo Hello")
	if result == null:
		push_error("Command returned no result.")
	elif not result.is_ok():
		push_error(result.message)
```

## Local commander example

```gdscript
func _ready() -> void:
	var config := GodecoCommandsConfig.new()
	config.input_prefix = "!"
	config.command_paths = []

	var commander := GodecoCommander.new(config)
	var help_command := GodecoCommand.new(&"help")
	help_command.set_callback(_show_help)
	var error: Error = commander.register_command(help_command)
	if error != OK:
		push_error("Could not register help: %s" % error_string(error))

	var result: GodecoCommandResult = commander.execute("!help")
	if not result.is_ok():
		push_error(result.message)

func _show_help(_call: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new("Standalone commands")
```

## Folder discovery

Call `register_from_directory()` to scan another folder after creating a commander:

```gdscript
func register_commands(commander: GodecoCommander) -> void:
	if commander == null:
		push_error("Commander is unavailable.")
		return
	var error: Error = commander.register_from_directory("res://commands/production")
	if error != OK:
		push_warning("Could not register command scripts: %s" % error_string(error))
```

Command scripts extend `GodecoCommandProvider` and implement `get_commands(commander)`:

```gdscript title="res://commands/production/hello.gd"
extends GodecoCommandProvider

func get_commands(_commander: GodecoCommander) -> Array[GodecoCommand]:
	return [GodecoCommand.new(&"hello").set_callback(_hello)]

func _hello(_call: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new("Hello!")
```

The commander keeps loaded script instances alive so their functions stay callable. A missing folder produces a warning and `register_from_directory()` returns `OK`; other scan failures produce warnings and return an error code. Older discovery scripts that extend `RefCounted` directly must be updated to extend `GodecoCommandProvider`. When exporting with selected resources, include your command script folders or add an include filter such as `*.gd`. Exclude development commands from release exports and verify they are unavailable in the exported game.

## Suggestions

Create a `GodecoCommandsSuggestor` for your commander to get fuzzy command and argument suggestions:

```gdscript
func _ready() -> void:
	var commander: GodecoCommander = GodecoCommander.new_global(&"suggestions")
	if commander == null:
		push_error("Could not create the suggestions commander.")
		return
	var suggestor := GodecoCommandsSuggestor.new(commander)
```

- `get_suggested_commands(query)` finds matching command names.
- `get_suggestions_at(text, position, max_return, replacement_range, data)` returns candidates at the caret, respects `input_prefix`, and passes `data` to dynamic suggestion functions via `GodecoCommandCall`.
- `apply_suggestion_at(text, suggestion, position)` computes the updated text and caret column for a `LineEdit`:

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

## Results and formats

`GodecoCommandResult` holds a `message`, `status`, `format`, and optional `data`:

```gdscript
return GodecoCommandResult.new(
	"Saved.",
	GodecoCommandResult.Status.OK,
	GodecoCommandResult.Format.PLAIN_TEXT,
	{ "saved_id": 42 },
)
```

`Format.PLAIN_TEXT` is the default (including for the built-in `help` command). Use `Format.BBCODE` when returning styled rich text:

```gdscript
return GodecoCommandResult.new(
	"[b]Saved[/b]",
	GodecoCommandResult.Status.OK,
	GodecoCommandResult.Format.BBCODE,
)
```

Escape plain-text results before displaying them in a BBCode-enabled `RichTextLabel`, as the included console does.

## Console and chat examples

`addons/godeco_commands/examples/` has two sample UIs you can copy or instance. Run `console/console_example.tscn` or `chat/chat_example.tscn` to try them.

| Scene | What it is |
| --- | --- |
| `console/console.tscn` | Developer console with its own dark styling |
| `console/console_unstyled.tscn` | The same console using your project's theme |
| `chat/chat.tscn` | Chat box that runs `/` commands, using your project's theme |

Both consoles have a `clear` command, Up/Down history, Tab completion, and explicit `PLAIN_TEXT`/`BBCODE` handling.

| Inspector property | Default | Purpose |
| --- | --- | --- |
| `context_id` | `&"console"` | Global commander ID when `global_context` is `true` |
| `context_config` | `null` | Optional `GodecoCommandsConfig` used when creating a new commander |
| `global_context` | `true` | Set to `false` to use a local commander instead of a shared one |
| `input_key_name` | `&"console"` | Input Map action that toggles the console |
| `error_color` | Light red | Text color for failed commands |

If a shared commander with `context_id` already exists before the console enters the scene tree, the console reuses it instead of `context_config`. The console removes its `clear` command in `_exit_tree()`.

```gdscript
const CONFIG: GodecoCommandsConfig = preload("res://godeco_commands.config.tres")
const CONSOLE: PackedScene = preload("res://addons/godeco_commands/examples/console/console.tscn")

func _ready() -> void:
	var console: Node = CONSOLE.instantiate()
	console.set("context_config", CONFIG)
	add_child(console)
```

> [!TIP]
> Define an Input Map action named `console` (or set `input_key_name`) to toggle the console with a key. If the action is missing, the console logs a warning and can still be shown with `toggle()`.

## Command history

`GodecoCommandHistory` stores submitted commands independently of any UI:

```gdscript
func _ready() -> void:
	var history := GodecoCommandHistory.new(100)
	history.add("help")
	var previous: String = history.previous("")
	var next: String = history.next(previous)
```

The first `previous()` call saves the current draft, and `next()` restores it after the newest entry. Blank entries are ignored, `0` disables storage, and negative limits log an error. Pass `true` as the second argument (`GodecoCommandHistory.new(100, true)`) to keep duplicate entries instead of moving them to the end.

## Migrating from Godeco Console

| Old Godeco Console | New Godeco Commands |
| --- | --- |
| `addons/godeco_console` | `addons/godeco_commands` |
| `GodecoCommandContext` / autoload manager | `GodecoCommander` and `new_global()` / `get_global()` / `remove_global()` |
| `GodecoCommandInvocation` | `GodecoCommandCall` |
| `submit()` | `is_command()` followed by `execute()` |
| No-argument suggestor constructor | `GodecoCommandsSuggestor.new(commander)` |
| Command provider base class | `GodecoCommandProvider` |

There is no separate convenience action API; your project controls UI actions directly.

## Addon folder layout

- `scripts/core/` — commander, registry, executor, command definitions, config, and parser
- `scripts/helpers/` — autocomplete suggestor, suggestion edit, and command history
- `scripts/types/` — built-in argument converters and `GodecoCommandType`
- `commands/production/` — built-in production command scripts (`help`)
- `commands/dev/` — optional development-only command scripts
- `demo/` — optional sample debug console scene and script
- `tests/` — headless probes and test fixtures

## Testing

Run these commands from the Godot development project root (`godot/`):

```powershell
godot --headless --path . --editor --quit
godot --headless --path . --script res://addons/godeco_commands/tests/run_probes.gd
godot --headless --path . res://addons/godeco_commands/tests/silent_callback_probe.tscn
godot --headless --path . res://addons/godeco_commands/tests/suggestion_selection_probe.tscn
godot --headless --path . res://addons/godeco_commands/tests/contexts_probe.tscn
godot --headless --path . --script res://addons/godeco_commands/tests/context_suggestor_probe.gd
godot --headless --path . --script res://addons/godeco_commands/tests/multi_context_probe.gd
```
