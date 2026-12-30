---
title: Configuration
description: Configure discovery, prefixes, and Boolean tokens per commander.
---

Create `GodecoCommandsConfig` as a resource and pass it to `GodecoCommander.new(config)` or `GodecoCommander.new_global(id, config)`.

```gdscript
var config := GodecoCommandsConfig.new()
config.input_prefix = "/"
config.command_paths = ["res://commands/production"]
config.true_tokens = PackedStringArray(["true", "yes", "on", "1"])
config.false_tokens = PackedStringArray(["false", "no", "off", "0"])

var context := GodecoCommander.new(config)
```

Omitting the config creates a fresh default config. There is no project-wide configuration setting.

## Properties

| Property | Default | Purpose |
| --- | --- | --- |
| `input_prefix` | `""` | Text required at the beginning of command input |
| `command_paths` | Production and development directories | Directories recursively scanned for `.gd` command scripts |
| `true_tokens` | `["true", "yes", "on", "1"]` | Case-insensitive tokens converted to `true` |
| `false_tokens` | `["false", "no", "off", "0"]` | Case-insensitive tokens converted to `false` |

The default production and development paths are:

- `res://addons/godeco_commands/commands/production`
- `res://addons/godeco_commands/commands/dev`

Set `command_paths = []` to avoid discovery. The default config discovers both built-in directories. Duplicate command directory paths are ignored.

## Prefix behavior

The prefix must appear exactly at the beginning of input.

- `execute("/help")` strips `/` before parsing.
- `execute("help")` with prefix `/` returns `Input is not a command`.
- `execute("//help")` strips only `/`, leaving `/help` to be resolved as the command name.
- `execute("/")` is a command-empty error.
- Unicode prefixes use character offsets in suggestions.

With an empty prefix, `execute()` accepts all nonblank input and `is_command()` rejects empty or whitespace-only input.

## Shared configuration

A commander keeps and uses the supplied config resource directly. Configuring the same resource for multiple commanders shares later property changes.

Changing `input_prefix` can invalidate cached suggestion selections, because a suggestor requires a matching prefix and renewed suggestion query.

## Named commanders

```gdscript
var context: GodecoCommander = GodecoCommander.new_global(&"game", config)
if context == null:
	push_error("Could not create the game context.")
```

The static global registry starts empty. IDs must be nonempty and unique. `get_global(id)` returns `null` for an unknown ID. `remove_global(id)` removes the ID and invalidates existing handles.
