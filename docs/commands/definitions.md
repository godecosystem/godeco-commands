---
title: Command definitions
description: Create, register, update, and remove commands.
---

A `GodecoCommand` describes one callable command. Create definitions in a function or lifecycle callback, then register them with a `GodecoCommander`.

## Define a command

```gdscript
func _ready() -> void:
	var context := GodecoCommander.new()
	var reload := GodecoCommand.new(&"reload")
	reload.set_description("Reloads the current level.")
	reload.set_aliases([&"restart"])
	reload.set_callback(_reload)

	var error: Error = context.register_command(reload)
	if error != OK:
		push_error("Could not register reload: %s" % error_string(error))

func _reload(_invocation: GodecoCommandCall) -> GodecoCommandResult:
	reload_level()
	return GodecoCommandResult.new("Level reloaded.")
```

Command names and aliases are resolved case-insensitively. Empty names, duplicate names or aliases, invalid callbacks, duplicate argument names, and invalid argument definitions fail registration with a Godot `Error`.

## Callback contract

Set the callback with `set_callback()`. The callback must accept exactly one `GodecoCommandCall` and may return a `GodecoCommandResult` or `null`.

- Returning `GodecoCommandResult` supplies a status and optional output.
- Returning `null` produces a successful result with an empty message.
- Returning another value produces an error result.
- Callbacks must complete synchronously.

## Register and remove

```gdscript
var error: Error = context.register_command(command)
if error != OK:
	push_error(error_string(error))

var remove_error: Error = context.remove_command(&"reload")
if remove_error != OK:
	push_error(error_string(remove_error))
```

Use `get_command(name)` to look up a canonical name or alias, `get_commands()` for the sorted registered list, and `remove_command()` for explicit cleanup.

Remove commands owned by nodes from `_exit_tree()` when that callback node exits the scene tree. Execution through a command whose callback target has been freed returns an error.

## Definition changes

A registered command's callback or definition is compared by metadata. Changing the name, aliases, callback, argument names, types, optionality, variadic flags, defaults, or choices removes the command on the next registry lookup or other registry operation.

To intentionally update a definition, remove the command and register a newly constructed definition instead of leaving stale registrations.

## Invocation data

`GodecoCommandCall` exposes:

| Member | Purpose |
| --- | --- |
| `commander` | The `GodecoCommander` that originated the call |
| `data` | The caller-supplied dictionary passed to `execute()` |
| `arguments` | Typed argument values |
| `provided_arguments` | Names explicitly supplied by the caller |

```gdscript
var result: GodecoCommandResult = context.execute(
	"greet Ada",
	{ "chat_peer": get_instance_id() },
)

func _greet(invocation: GodecoCommandCall) -> GodecoCommandResult:
	var peer: int = int(invocation.data.get("chat_peer", -1))
	return GodecoCommandResult.new("Greeting sent to %d." % peer)
```

Use `has_arg()`, `was_provided()`, and `get_arg()` to inspect values. `was_provided()` distinguishes an explicitly supplied optional argument from a fallback default.
