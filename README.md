## Godeco Commands

The [Godeco Commands addon](godot/addons/godeco_commands/README.md) lets you add typed chat commands, cheat codes, and debug tools to a Godot 4.8 game without writing your own text-parsing or argument-checking code. This module contains the addon source and its Godot development project (`godot/project.godot`).

> [!NOTE]
> Godeco Commands is the new name for the Godeco Console addon.

## What the addon provides

- **Isolated or shared commanders**: Create a local `GodecoCommander` or share one by ID with `GodecoCommander.new_global()`—no autoload required.
- **Typed arguments and folder discovery**: Register commands in code or load them automatically from folders in `command_paths` (set `command_paths = []` to start empty, or call `register_from_directory()` later).
- **Per-commander configuration**: Customize command prefixes, script folders, and accepted Boolean words with `GodecoCommandsConfig`. There is no project-wide setting.
- **Autocomplete and history**: Build fuzzy suggestions with `GodecoCommandsSuggestor.new(commander)` and track submitted lines with `GodecoCommandHistory`.
- **Structured results**: Read typed arguments and caller data from `GodecoCommandCall`, and return plain-text, BBCode, or data-backed `GodecoCommandResult` values.

## Quick examples

### Create a commander

Create a `GodecoCommandsConfig` resource at `res://chat_commands.tres` and set **Input Prefix** to `/` in the Inspector. Use `new_global()` when multiple scenes need the same commander by ID:

```gdscript
const CHAT_CONFIG: GodecoCommandsConfig = preload("res://chat_commands.tres")

func _ready() -> void:
	var commander: GodecoCommander = GodecoCommander.new_global(&"chat", CHAT_CONFIG)
	if commander == null:
		push_error("Could not create the chat commander.")
```

Or keep a standalone commander local to one script:

```gdscript
func _ready() -> void:
	var commander := GodecoCommander.new()
	print(commander.execute("help").message)
```

### Use commands with chat

Check `is_command()` before calling `execute()` so regular chat messages stay normal chat:

```gdscript
func submit_chat(chat_commander: GodecoCommander, input: String) -> void:
	if chat_commander == null:
		push_error("Chat commander is unavailable.")
		return

	if not chat_commander.is_command(input):
		send_chat_message(input)
		return

	var result: GodecoCommandResult = chat_commander.execute(
		input,
		{ "chat_peer": get_instance_id() },
	)
	if not result.is_ok():
		push_error(result.message)
```

The prefix must appear at the very start of the input, and submitting only the prefix (such as `"/"`) returns an error. Inside a command function, `call.commander` is the commander that ran it and `call.data` holds the dictionary passed to `execute()`.

### Register, remove, and return results

Use `register_command(command)` to add a command and `remove_command(name)` to remove it. Always remove commands owned by a `Node` in `_exit_tree()`.

Return a `GodecoCommandResult` with an optional fourth argument for extra data:

```gdscript
return GodecoCommandResult.new(
	"Saved",
	GodecoCommandResult.Status.OK,
	GodecoCommandResult.Format.PLAIN_TEXT,
	{ "id": 42 },
)
```

Wrap vector values that contain spaces in quotes (such as `"(1, 2, 3)"`), avoid unclosed quotes, and ensure any optional argument with allowed choices has a default that is one of those choices.

## Demo console and built-in help

The sample console (`godot/addons/godeco_commands/demo/demo-console.tscn`) uses the shared ID `&"console"` by default (or a local commander with `context_config`), registers a `clear` command, supports Up/Down history and Tab completion, escapes plain text, and renders BBCode only for `Format.BBCODE` results. The built-in `help` command returns plain text.

## Public names

| Role | Name or path |
| --- | --- |
| Addon folder | `addons/godeco_commands` |
| Commander | `GodecoCommander` |
| Configuration | `GodecoCommandsConfig` |
| Discovered command provider | `GodecoCommandProvider` |
| Call context | `GodecoCommandCall` |
| Suggestor | `GodecoCommandsSuggestor` |
| Suggestion edit | `GodecoCommandSuggestionEdit` |
| History | `GodecoCommandHistory` |

See the [addon README](godot/addons/godeco_commands/README.md) for full configuration details, examples, result formats, migration notes, and folder layout.

## Testing

With Godot 4.8 on `PATH`, run these commands from the `modules/godeco-commands` folder to import the project and run all headless probes:

```powershell
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://addons/godeco_commands/tests/run_probes.gd
godot --headless --path godot res://addons/godeco_commands/tests/contexts_probe.tscn
godot --headless --path godot --script res://addons/godeco_commands/tests/context_suggestor_probe.gd
godot --headless --path godot --script res://addons/godeco_commands/tests/multi_context_probe.gd
godot --headless --path godot res://addons/godeco_commands/tests/silent_callback_probe.tscn
godot --headless --path godot res://addons/godeco_commands/tests/suggestion_selection_probe.tscn
```

## Releases

Run **Prepare release** manually on `main` to test the addon and create a draft release, then review and publish the draft on GitHub. The first release is `v1.0.0`, and later releases follow Conventional Commits (defaulting to a patch release). The workflow injects the version into the packaged plugin without modifying source files. Resolve any existing drafts or conflicting tags before running it again.
