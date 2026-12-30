---
title: Command discovery
description: Discover command scripts from configured directories and export them safely.
---

A commander scans configured directories when it is created and can also scan directories explicitly.

## Configure directories

`GodecoCommandsConfig.command_paths` is an array of `res://` directory paths. The defaults are:

```text
res://addons/godeco_commands/commands/production
res://addons/godeco_commands/commands/dev
```

Set paths to an empty array for a commander with no discovered commands:

```gdscript
var config := GodecoCommandsConfig.new()
config.command_paths = []
var context := GodecoCommander.new(config)
```

Directories are scanned recursively. A script instance is kept alive so its callbacks remain valid. Discovery failures are returned as Godot `Error` values and also logged.

## Command script contract

Command scripts extend `RefCounted`, not a Godeco-specific base class:

```gdscript title="res://commands/production/hello.gd"
extends RefCounted

func get_commands(_commander: GodecoCommander) -> Array[GodecoCommand]:
	return [GodecoCommand.new(&"hello").set_callback(_hello)]

func _hello(_invocation: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new("Hello!")
```

The script must define `get_commands(commander) -> Array[GodecoCommand]`. The supplied commander is the context performing discovery. Every item must be a `GodecoCommand`.

Use `register_from_directory()` to add a directory after creation:

```gdscript
var error: Error = context.register_from_directory("res://commands/production")
if error != OK:
	push_error("Could not discover commands: %s" % error_string(error))
```

The directory must be a non-root `res://` path.

## Exported resources

Discovery loads `.gd` command scripts dynamically. When your export filter includes selected resources, include the script paths or add an include filter such as `*.gd`.

The development project export preset demonstrates `export_filter="all_resources"` and `include_filter="*.gd"`. The shipped demo can verify discovery in an exported build.

> [!WARNING]
> Development command scripts are not automatically disabled in release exports. The default development directory may expose development commands if it is included. Configure `command_paths` to production-only paths or exclude the development directory for exported builds.
