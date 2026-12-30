---
title: Quick Start
description: Install Godeco Commands and create your first local command.
---

## Requirements

- A Godot 4.8 project.
- The `addons/godeco_commands` folder from the addon.

## Install the addon

<!-- godeco:steps -->

1. **Copy the addon into your project**

   Copy `addons/godeco_commands` into your project's `addons` folder so that `plugin.cfg` sits at `res://addons/godeco_commands/plugin.cfg`.

2. **Open the project in Godot 4.8**

   Open or reload your project in Godot 4.8 so the editor scans the new scripts and registers classes like `GodecoCommander` and `GodecoCommand`.

> [!NOTE]
> You do not need to enable the plugin or add an autoload. The plugin entry only stores addon metadata.

## Run your first command

<!-- godeco:steps -->

1. **Create a config resource**

   In Godot's **FileSystem** dock, create a `GodecoCommandsConfig` resource and save it as `res://commands.config.tres`. Select it and clear **Command Paths** in the Inspector to start without automatically discovered commands.

2. **Add a command**

   Attach this script to a `Node` in a test scene. It creates a commander, registers an `echo` command, and runs `echo Hello`:

   ```gdscript
   extends Node

   const COMMANDS_CONFIG: GodecoCommandsConfig = preload("res://commands.config.tres")

   func _ready() -> void:
       var commander := GodecoCommander.new(COMMANDS_CONFIG)

       var echo := GodecoCommand.new(&"echo")
       echo.add_argument(GodecoCommandArgument.new(&"message"))
       echo.set_callback(_echo)

       var error: Error = commander.register_command(echo)
       if error != OK:
           push_error("Could not register echo: %s" % error_string(error))
           return

       var result: GodecoCommandResult = commander.execute("echo Hello")
       if not result.is_ok():
           push_error(result.message)
       elif result.has_message():
           print(result.message)

   func _echo(call: GodecoCommandCall) -> GodecoCommandResult:
       var message: String = String(call.get_arg(&"message", ""))
       return GodecoCommandResult.new(message)
   ```

3. **Run the scene**

   Check Godot's **Output** panel. You should see `Hello`.

## Next steps

Learn how to add aliases and clean up commands in [Command Definitions](../commands/definitions.md), or customize prefixes and folders in [Configuration](../advanced/configuration.md).
