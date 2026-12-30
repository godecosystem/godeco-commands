---
title: Custom Argument Types
description: Add project-specific converters for command arguments.
---

## When to build a custom type

If a command needs a game-specific value that the built-in types do not cover—such as an item ID, a faction code, or normalized uppercase text—create a custom converter by extending `GodecoCommandType`. That way, validation and error messages happen automatically before your command function runs.

## Create a custom type

<!-- godeco:steps -->

1. **Extend `GodecoCommandType`**

   Create a script that extends `GodecoCommandType` and implements `parse_token()`, `get_type_name()`, and `get_default_value()`:

   ```gdscript title="res://scripts/uppercase_type.gd"
   class_name UppercaseType
   extends GodecoCommandType

   func parse_token(
       token: String,
       _config: GodecoCommandsConfig,
   ) -> GodecoCommandTypeResult:
       return GodecoCommandTypeResult.new(true, token.to_upper())

   func get_type_name() -> String:
       return "uppercase text"

   func get_default_value() -> Variant:
       return ""
   ```

2. **Pass the converter to `GodecoCommandArgument`**

   Supply a new instance of your converter as the second argument when creating the command argument:

   ```gdscript
   var argument := GodecoCommandArgument.new(
       &"value",
       UppercaseType.new(),
   )
   ```

## Required methods

| Method | What it should do |
| --- | --- |
| `parse_token(token, config) -> GodecoCommandTypeResult` | Convert one piece of text into your value, or return a failure with an error message |
| `get_type_name() -> String` | Return a short label shown in command usage and error messages |
| `get_default_value() -> Variant` | Return the default value used when an optional argument has no fallback |

Return success or failure from `parse_token()` using `GodecoCommandTypeResult`:

```gdscript
# Success
return GodecoCommandTypeResult.new(true, parsed_value)

# Failure
return GodecoCommandTypeResult.new(false, null, "Expected a valid player ID.")
```

On success, `parsed_value` may be `null` if that makes sense for your game. On failure, always include a clear error message so players know what went wrong.

## Built-in converters

Before writing a custom type, check whether one of the built-in converters already fits (see [Arguments](../commands/arguments.md) for usage labels and parsed Godot types):

- `GodecoCommandBoolType` (uses `true_tokens` and `false_tokens` from the active `GodecoCommandsConfig`, ignoring letter case)
- `GodecoCommandIntType`, `GodecoCommandFloatType`
- `GodecoCommandStringType`, `GodecoCommandStringNameType`
- `GodecoCommandVector2Type`, `GodecoCommandVector2iType`
- `GodecoCommandVector3Type`, `GodecoCommandVector3iType`
- `GodecoCommandVector4Type`, `GodecoCommandVector4iType`
- `GodecoCommandColorType`

## Defaults and choices

When an optional argument is left out, Godeco Commands parses the fallback string you passed to `set_optional()`. If you left the fallback empty, it calls your converter's `get_default_value()` instead.

> [!WARNING]
> If an optional argument also uses `set_choices()`, its fallback (or `get_default_value()`) must match one of the allowed choices and parse cleanly through `parse_token()`. Otherwise, running the command returns an invalid-default error.
