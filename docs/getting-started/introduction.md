---
title: Introduction
description: Learn what Godeco Commands provides and how to use it in Godot 4.8.
---

Godeco Commands is a UI-agnostic, typed command framework for Godot 4.8. It turns text into typed command calls and returns structured results, while leaving the chat, console, editor, or game UI in your project.

It includes:

- Independent `GodecoCommander` contexts, optionally registered under a shared ID
- Typed positional arguments, choices, optional values, variadic values, and custom converters
- Plain-text and BBCode result formats
- Command and argument fuzzy suggestions
- Prefix filtering for chat-style text
- Command history and a reference console demo
- Recursive command-script discovery

The addon does not require a plugin or autoload. The addon entry provides metadata only, and its editor toggle has no effect on command execution.

## First concepts

A **commander** owns command registrations and configuration. Create one locally with `GodecoCommander.new()`, or register it by ID with `GodecoCommander.new_global()`.

A **command** defines a name, aliases, arguments, description, and one synchronous callback. A **commander** parses input and passes typed values through `GodecoCommandCall`.

A **result** contains a status, message, rendering format, and optional structured data. A client decides how to display or route that result.

## Minimal example

```gdscript
extends Node

var context := GodecoCommander.new()

func _ready() -> void:
	var greet := GodecoCommand.new(&"greet")
	greet.set_description("Greets someone.")
	greet.add_argument(GodecoCommandArgument.new(&"name").set_optional(true, "friend"))
	greet.set_callback(_greet)

	var error: Error = context.register_command(greet)
	if error != OK:
		push_error("Could not register greet: %s" % error_string(error))
		return

	var result: GodecoCommandResult = context.execute("greet Ada")
	if not result.is_ok():
		push_error(result.message)
	elif result.has_message():
		print(result.message)

func _greet(invocation: GodecoCommandCall) -> GodecoCommandResult:
	var name: String = String(invocation.get_arg(&"name", "friend"))
	return GodecoCommandResult.new("Hello, %s!" % name)
```

Continue with [Quick Start](../getting-started/installation.md), then define [commands](../commands/definitions.md) and [arguments](../commands/arguments.md).
