---
title: Command Definitions
description: Create, register, update, and remove commands.
---

## Create a command

When you want a typed word—like `reload` or `restart`—to trigger a GDScript function, describe it with a `GodecoCommand`. Build the command inside a function such as `_ready()`, then register it with a `GodecoCommander`.

```gdscript
extends Node

var commander: GodecoCommander

func _ready() -> void:
	commander = GodecoCommander.new()

	var reload := GodecoCommand.new(&"reload")
	reload.set_description("Reloads the current level.")
	reload.set_aliases([&"restart"])
	reload.set_callback(_reload)

	var error: Error = commander.register_command(reload)
	if error != OK:
		push_error("Could not register reload: %s" % error_string(error))

func _reload(_call: GodecoCommandCall) -> GodecoCommandResult:
	reload_level()
	return GodecoCommandResult.new("Level reloaded.")
```

Command names and aliases ignore letter case, so `reload`, `Reload`, and `RESTART` all run `_reload`. `register_command()` returns a Godot `Error` if a name is empty or already taken, if the function or an argument is invalid, or if two arguments share the same name.

## Write the command function

Pass a named GDScript function to `set_callback()`. That function must accept one `GodecoCommandCall` parameter and finish its work before returning.

- Return a `GodecoCommandResult` to report a status, message, or extra data.
- Return `null` (or leave the function as `-> void`) for a silent success with an empty message.
- Returning any other value turns into an error result.

## Manage commands

Use these methods on `GodecoCommander` to manage commands at runtime:

- `register_command(command)` adds a command.
- `get_command(name)` finds a command by its main name or any alias.
- `get_commands()` returns all registered commands in alphabetical order.
- `remove_command(name)` unregisters a command by name or alias.

```gdscript
func _exit_tree() -> void:
	if commander != null:
		commander.remove_command(&"reload")
```

> [!IMPORTANT]
> If a command's function belongs to a `Node`, remove that command in `_exit_tree()`. Trying to run a command after its node has left the scene tree returns an error.

## Update a command

A commander checks whether a registered command was edited after registration. If you change its name, aliases, function, or argument setup in place, the commander automatically drops it on the next check.

To change a command, remove the old one with `remove_command()` and register a new `GodecoCommand` instance.

## Arguments and caller data

Every time a command runs, Godeco Commands passes a `GodecoCommandCall` to your function with the parsed values and any extra data the caller sent to `execute()`:

| Member | What it holds |
| --- | --- |
| `commander` | The `GodecoCommander` that ran the command |
| `data` | The `Dictionary` passed as the second argument to `execute()` |
| `arguments` | All converted argument values, keyed by argument name |
| `provided_arguments` | Which arguments the player actually typed (excluding omitted defaults) |

```gdscript
var result: GodecoCommandResult = commander.execute(
	"greet Ada",
	{ "chat_peer": get_instance_id() },
)

func _greet(call: GodecoCommandCall) -> GodecoCommandResult:
	var peer: int = int(call.data.get("chat_peer", -1))
	return GodecoCommandResult.new("Greeting sent to %d." % peer)
```

Use `call.has_arg(&"name")` to check if a value exists, `call.get_arg(&"name", fallback)` to read it safely, and `call.was_provided(&"name")` to tell whether the player typed an optional argument or the command fell back to its default.
