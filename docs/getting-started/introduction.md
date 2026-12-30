---
title: Introduction
description: Learn what Godeco Commands provides and how to use it in Godot 4.8.
---

## Why use Godeco Commands

If players or testers can type commands into your game—like `/tp 10 20`, `heal 50`, or `godmode true`—you need a reliable way to split the text, check the numbers or words, and show helpful error messages when someone makes a typo. Godeco Commands takes care of all of that for you.

The addon focuses strictly on running commands and returning results. Your game still owns the chat box, debug console, or HUD that collects text and displays replies.

## What you get

- **Separate commanders**: Keep chat commands, debug cheats, and mini-game commands isolated, or share a commander across scenes by ID.
- **Typed arguments**: Convert player text into numbers, vectors, colors, Booleans, strings, or your own custom types, with support for optional defaults, fixed choices, and extra trailing words.
- **Autocomplete suggestions**: Offer fuzzy-matched command and argument hints as the player types.
- **Chat prefix checks**: Tell ordinary chat messages apart from `/commands` before running them.
- **Structured results**: Return plain text, BBCode, an error status, or extra data for your game code to inspect.
- **Folder-based discovery**: Organize command scripts into folders—such as `commands/production/` and `commands/dev/`—so you can drop in new commands without manual registration and leave out your `dev/` folder in production builds.
- **Extras included**: Track command history or drop in the included sample console.

> [!TIP]
> You do not need to enable the plugin in **Project Settings** or add an autoload. Once the files are in `res://addons/godeco_commands`, the classes are ready to use.

## Three concepts to know

- **Commander (`GodecoCommander`)**: Holds a list of commands and their settings. Create a local one with `GodecoCommander.new()`, or share one across scripts with `GodecoCommander.new_global(&"id")`.
- **Command (`GodecoCommand`)**: Pairs a command name (and optional aliases) with its arguments, help description, and the GDScript function that runs when the command is called.
- **Result (`GodecoCommandResult`)**: Returned by every `execute()` call. It tells your game whether the command succeeded, includes an optional message and format, and can carry extra data.

## A complete first example

Attach this script to any `Node` in a scene to create a commander, register a `greet` command with an optional name, and run it:

```gdscript
extends Node

var commander: GodecoCommander

func _ready() -> void:
	commander = GodecoCommander.new()

	var greet := GodecoCommand.new(&"greet")
	greet.set_description("Greets someone.")
	greet.add_argument(GodecoCommandArgument.new(&"name").set_optional(true, "friend"))
	greet.set_callback(_greet)

	var error: Error = commander.register_command(greet)
	if error != OK:
		push_error("Could not register greet: %s" % error_string(error))
		return

	var result: GodecoCommandResult = commander.execute("greet Ada")
	if not result.is_ok():
		push_error(result.message)
	elif result.has_message():
		print(result.message)

func _greet(call: GodecoCommandCall) -> GodecoCommandResult:
	var target_name: String = String(call.get_arg(&"name", "friend"))
	return GodecoCommandResult.new("Hello, %s!" % target_name)
```

When the scene runs, Godot prints `Hello, Ada!` in the Output panel. If you call `commander.execute("greet")` without a name, it falls back to `Hello, friend!`.

## Next steps

Follow the [Quick Start](../getting-started/installation.md) to install the addon, then explore [Command Definitions](../commands/definitions.md) and [Arguments](../commands/arguments.md).
