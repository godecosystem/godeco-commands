---
title: Installation
description: Add Godeco Commands to a Godot project.
---

Copy `addons/godeco_commands` into your project's `addons` directory.
The framework does not require a plugin or autoload; its editor toggle has no effect on command execution.

> [!NOTE]
> This page is retained for existing links. The expanded guide is [Quick Start](./getting-started/installation.md).

Create a standalone commander in a function:

```gdscript
func _ready() -> void:
	var commander := GodecoCommander.new()
	print(commander.execute("help").message)
```

By default, commanders discover the command scripts in their configured directories.
See the [addon README](https://github.com/godecosystem/godeco-commands/blob/main/godot/addons/godeco_commands/README.md) for the full API.
