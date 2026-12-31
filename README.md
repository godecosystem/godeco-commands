## Godeco Commands

If players or testers can type commands into your game—like `/tp 10 20`, `heal 50`, or `godmode true`—writing your own text parser, argument validation, and helpful error messages takes time away from your game. **Godeco Commands** handles all of that for **Godot 4.8** while your game stays in full control of the chat box, debug console, or HUD.

> [!NOTE]
> Godeco Commands is the new name for the Godeco Console addon. You do not need to enable a plugin in **Project Settings** or add an autoload—copy `addons/godeco_commands` into your project and the classes are ready to use.

## Why choose Godeco Commands

- **Isolated or shared commanders**: Keep chat commands, debug cheats, and mini-game commands separate with `GodecoCommander.new()`, or share one across scenes by ID with `GodecoCommander.new_global()`.
- **Typed arguments and folder discovery**: Parse numbers, vectors, colors, Booleans, strings, fixed choices, or custom types. Register commands in code or load them automatically from folders in `command_paths` (such as `prod/` and `dev/`).
- **Per-commander configuration**: Customize command prefixes (like `/`), script folders, and accepted Boolean words with `GodecoCommandsConfig`.
- **Fuzzy autocomplete and history**: Offer command and argument suggestions with `GodecoCommandsSuggestor.new(commander)` and track submitted lines with `GodecoCommandHistory`.
- **Structured results**: Read typed arguments and caller data from `GodecoCommandCall`, and return plain-text, BBCode, or data-backed `GodecoCommandResult` values.
- **Console and chat examples included**: Try or adapt the scenes in `godot/addons/godeco_commands/examples/`, with Up/Down history, Tab completion, and built-in `help` and `clear` commands.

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

## Documentation

Read the full guides on the [Godecosystem documentation site](https://godecosystem.github.io/godecosystem/docs/commands), or browse them in this repository:

- [Introduction](docs/getting-started/introduction.md) — why Godeco Commands exists and a complete first example.
- [Quick Start](docs/getting-started/installation.md) — install the addon and configure your first commander.
- [Packaged addon README](godot/addons/godeco_commands/README.md) — full configuration details, examples, result formats, and migration notes.

## Testing

This repository contains the addon source in `godot/addons/godeco_commands` and its Godot 4.8 development project in `godot/project.godot`.

With Godot 4.8 on `PATH`, run these commands from the repository root to import the project and run all headless probes:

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

## Part of Godecosystem

Godeco Commands is part of the [Godecosystem](https://github.com/godecosystem) suite of Godot 4.8 addons: [Commands](https://github.com/godecosystem/godeco-commands), [Git Version](https://github.com/godecosystem/godeco-git-version), [Router](https://github.com/godecosystem/godeco-router), [Settings](https://github.com/godecosystem/godeco-settings), and [UI](https://github.com/godecosystem/godeco-ui).
