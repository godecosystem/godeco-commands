---
title: Quick Start
description: Install Godeco Commands and create your first local command.
---

This guide is for adding the addon to a Godot 4.8 project.

## Add the addon

<!-- godeco:steps -->

1. **Copy the addon**

   Copy the `addons/godeco_commands` directory into your project's `addons` directory.

2. **Open the project**

   Open or reload the project in Godot 4.8.

3. **Optionally enable the addon**

   Enable the addon entry in **Project > Project Settings > Plugins** if you want to enable its metadata entry.

<!-- godeco:tree -->
```text
your-project/
  addons/
    godeco_commands/
      commands/
      scripts/
      demo/
      plugin.cfg
  project.godot
```

The addon entry is metadata only. It does not register an autoload, and enabling or disabling the plugin entry does not change command execution.

## Create and execute a local commander

Create a local commander and register a command in a `Node` script:

```gdscript
extends Node

func _ready() -> void:
	var config := GodecoCommandsConfig.new()
	config.command_paths = []
	var context := GodecoCommander.new(config)

	var echo := GodecoCommand.new(&"echo")
	echo.add_argument(GodecoCommandArgument.new(&"message"))
	echo.set_callback(func(invocation: GodecoCommandCall) -> GodecoCommandResult:
		return GodecoCommandResult.new(String(invocation.get_arg(&"message", "")))
	)

	var error: Error = context.register_command(echo)
	if error != OK:
		push_error("Could not register echo: %s" % error_string(error))
		return

	var result: GodecoCommandResult = context.execute("echo Hello")

	if not result.is_ok():
		push_error(result.message)
	elif result.has_message():
		print(result.message)
```

By default, the commander discovers scripts under:

- `res://addons/godeco_commands/commands/production`
- `res://addons/godeco_commands/commands/dev`

This includes the built-in `help` command and `?` alias.

To start with no command scripts, set `command_paths` to an empty array:

```gdscript
var config := GodecoCommandsConfig.new()
config.command_paths = []
var context := GodecoCommander.new(config)
```

The default constructor creates a fresh default `GodecoCommandsConfig`. There is no project-wide configuration setting. Pass a resource to share or customize configuration for a commander.

> [!NOTE]
> Godeco Commands also supports optional named contexts for sharing a commander between systems. Named contexts are stored by ID; they do not require an autoload.

Next, read [Command definitions](../commands/definitions.md) or [Configuration](../advanced/configuration.md).
