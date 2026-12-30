---
title: Command Discovery
description: Discover command scripts from configured directories and export them safely.
---

## Why use command discovery

Once your game has more than a handful of commands, registering every one in a single setup script gets messy—and keeping debug cheats out of player builds becomes error-prone.

Command discovery lets you organize `.gd` command scripts into folders and load only the folders each build needs. A common pattern for a debug menu or console is splitting player-safe commands from developer cheats:

<!-- godeco:tree -->
```text
commands/
  production/
    help.gd
    unstuck.gd
  dev/
    godmode.gd
    spawn_item.gd
```

For a production build, you simply leave out the `dev/` folder—no `if` checks scattered across your command scripts.

## Production and dev folders

Each commander scans the `res://` folders listed in `GodecoCommandsConfig.command_paths` (including all subfolders) as soon as it is created. By default, a fresh config scans:

- `res://addons/godeco_commands/commands/production`
- `res://addons/godeco_commands/commands/dev`

Create a `GodecoCommandsConfig` resource in Godot's **FileSystem** dock and save it as `res://commands.config.tres`. In the Inspector, set **Command Paths** to `res://commands/production` and `res://commands/dev`. Add the addon's production folder too if you want its built-in `help` command.

Preload the saved resource when creating the commander:

```gdscript
const COMMANDS_CONFIG: GodecoCommandsConfig = preload("res://commands.config.tres")

var commander := GodecoCommander.new(COMMANDS_CONFIG)
```

To disable automatic scanning completely and register commands only in code, clear **Command Paths** in the Inspector.

The commander keeps each loaded script instance alive so its command functions stay valid. A missing folder produces a warning and is skipped; other folders are still scanned. Invalid paths, folders that cannot be opened, and invalid scripts also produce warnings.

## Add a command script

<!-- godeco:steps -->

1. **Create a command provider**

   Save a `.gd` file inside one of your command folders (for example, `res://commands/production/hello.gd`). Extend `GodecoCommandProvider` and implement `get_commands(commander) -> Array[GodecoCommand]`. The commander is passed in if your commands need to use it:

   ```gdscript title="res://commands/production/hello.gd"
   extends GodecoCommandProvider

   func get_commands(_commander: GodecoCommander) -> Array[GodecoCommand]:
       return [GodecoCommand.new(&"hello").set_callback(_hello)]

   func _hello(_call: GodecoCommandCall) -> GodecoCommandResult:
       return GodecoCommandResult.new("Hello!")
   ```

2. **Point a commander at the folder**

   Include the folder in your config's **Command Paths** before creating the commander, or call `register_from_directory()` afterward to load commands from another folder:

   ```gdscript
   var error: Error = commander.register_from_directory("res://commands/production")
   if error != OK:
       push_warning("Could not discover commands: %s" % error_string(error))
   ```

> [!NOTE]
> Always pass a specific folder under `res://`, such as `res://commands/production`. Scanning the project root (`res://`) directly is not allowed.

`register_from_directory()` also warns and returns `OK` when the folder is missing. Other scan failures return an error code so your script can handle them.

> [!IMPORTANT]
> Older discovery scripts that extend `RefCounted` directly must be updated to extend `GodecoCommandProvider`. Scripts without the required base class are skipped with a warning.

## Export command scripts

Because discovery loads `.gd` files at runtime, Godot's exporter must include them in your build. If your export preset only exports selected resources, include your command folders or add an include filter such as `*.gd` (the addon's development project uses `export_filter="all_resources"` and `include_filter="*.gd"`).

> [!WARNING]
> Godeco Commands does not automatically disable development commands in release builds. Exclude `res://commands/dev/` from your release export preset, or use a production-only config. Check the exported game to confirm development commands are unavailable. A missing-folder warning is not a security check.
