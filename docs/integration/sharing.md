---
title: Sharing Commanders
description: Share one commander across scenes by ID without adding an autoload.
---

## Why share a commander

In most games, the UI that collects input (like a debug console or chat box) lives in a different scene from the gameplay nodes that register commands (like a player, inventory, or level manager).

Instead of creating an autoload, register a shared commander under a `StringName` ID with `GodecoCommander.new_global()`. Any script can fetch it with `GodecoCommander.get_global()`, and different IDs (such as `&"console"` and `&"chat"`) stay completely separate.

## Create or reuse a commander

When more than one scene might load first, check `get_global()` before calling `new_global()`—the same pattern used by the included console example:

```gdscript title="console_ui.gd"
extends Control

const CONSOLE_CONFIG: GodecoCommandsConfig = preload("res://commands.config.tres")

@export var commander_id: StringName = &"console"

var _commander: GodecoCommander


func _ready() -> void:
	_commander = GodecoCommander.get_global(commander_id)
	if _commander == null:
		_commander = GodecoCommander.new_global(commander_id, CONSOLE_CONFIG)

	if _commander == null:
		push_error("Could not create shared commander '%s'." % commander_id)
		return
```

`new_global()` returns `null` if the ID is blank or already registered. If a shared commander with that ID already exists, `get_global()` returns it directly without applying `CONSOLE_CONFIG`.

## Add and clean up scene commands

Any node in another scene can look up the shared commander, register commands for as long as that node is active, and remove them in `_exit_tree()`:

```gdscript title="player_commands.gd"
extends Node

var _commander: GodecoCommander


func _ready() -> void:
	_commander = GodecoCommander.get_global(&"console")
	if _commander == null:
		return

	var heal := GodecoCommand.new(&"heal")
	heal.set_description("Restores the player's health.")
	heal.add_argument(GodecoCommandArgument.new(&"amount", GodecoCommandIntType.new()))
	heal.set_callback(_heal)

	var error: Error = _commander.register_command(heal)
	if error != OK:
		push_error("Could not register heal: %s" % error_string(error))


func _exit_tree() -> void:
	if _commander != null and _commander.get_command(&"heal") != null:
		_commander.remove_command(&"heal")


func _heal(call: GodecoCommandCall) -> GodecoCommandResult:
	var amount: int = int(call.get_arg(&"amount", 0))
	return GodecoCommandResult.new("Healed for %d." % amount)
```

> [!IMPORTANT]
> Always remove commands owned by a `Node` inside `_exit_tree()`. Trying to run a command after its node has left the scene tree returns an error.

## Remove a shared commander

When a game mode or UI completely shuts down and no longer needs its shared commander, remove it by ID:

```gdscript
var error: Error = GodecoCommander.remove_global(&"console")
if error != OK:
	push_warning("Could not remove shared commander: %s" % error_string(error))
```

Calling `remove_global()` clears all registered commands and invalidates any existing variable still pointing to that commander. Once removed, you can register a new commander under the same ID later.
