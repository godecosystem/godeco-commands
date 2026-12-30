---
title: Installation
description: Add Godeco Commands to a Godot project.
---

## Add Godeco Commands to your project

Install Godeco Commands when you want typed chat commands, cheat codes, or debug tools in Godot without writing your own text parser.

> [!NOTE]
> This page is kept for existing links. For a full walkthrough with your first custom command, see the [Quick Start](./getting-started/installation.md).

<!-- godeco:steps -->

1. **Copy the addon folder**

   Copy `addons/godeco_commands` into your project's `addons` folder so it lives at `res://addons/godeco_commands`.

2. **Open the project in Godot 4.8**

   Open or reload your project in Godot 4.8 so Godot registers the addon's classes. You do not need to enable the plugin in **Project Settings** or add an autoload.

## Run a quick check

Create a commander in any `Node` script and run the built-in `help` command to verify the setup:

```gdscript
extends Node

func _ready() -> void:
	var commander := GodecoCommander.new()
	print(commander.execute("help").message)
```

When a commander is created, it automatically scans its configured command folders, which include the built-in `help` command. For the full API overview and examples, see the [addon README](https://github.com/godecosystem/godeco-commands/blob/main/godot/addons/godeco_commands/README.md).
