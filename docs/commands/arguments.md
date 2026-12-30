---
title: Arguments
description: Parse typed positional command arguments, choices, defaults, and variadic values.
---

Arguments are positional. `GodecoCommandArgument.new(name, type)` creates an argument; omitting the type uses `GodecoCommandStringType`.

```gdscript
var count := GodecoCommandArgument.new(&"count", GodecoCommandIntType.new())
count.set_description("Number of times to repeat.")

var command := GodecoCommand.new(&"repeat")
command.add_argument(count)
command.set_callback(_repeat)

func _repeat(invocation: GodecoCommandCall) -> GodecoCommandResult:
	var count: int = int(invocation.get_arg(&"count", 0))
	return GodecoCommandResult.new("Repeated %d times." % count)
```

## Built-in types

| Converter | Usage label | Parsed Godot value |
| --- | --- | --- |
| `GodecoCommandBoolType` | `bool` | `bool` |
| `GodecoCommandIntType` | `int` | `int` |
| `GodecoCommandFloatType` | `float` | `float` |
| `GodecoCommandStringType` | `string` | `String` |
| `GodecoCommandStringNameType` | `name` | `StringName` |
| `GodecoCommandVector2Type` | `vec2` | `Vector2` |
| `GodecoCommandVector2iType` | `vec2i` | `Vector2i` |
| `GodecoCommandVector3Type` | `vec3` | `Vector3` |
| `GodecoCommandVector3iType` | `vec3i` | `Vector3i` |
| `GodecoCommandVector4Type` | `vec4` | `Vector4` |
| `GodecoCommandVector4iType` | `vec4i` | `Vector4i` |
| `GodecoCommandColorType` | `color` | `Color` |

The string converter accepts any token. Integer and float converters use Godot-valid integer and float tokens. Color accepts a Godot color name or hexadecimal color string.

## Optional and variadic arguments

```gdscript
var limit := GodecoCommandArgument.new(&"limit", GodecoCommandIntType.new())
limit.set_optional(true, "30")

var names := GodecoCommandArgument.new(&"names")
names.set_variadic()
```

`set_optional(enabled, fallback)` makes an argument omissible. An empty fallback uses the converter's default value. Variadic arguments collect remaining tokens into an array and must be the final argument.

Execution errors include usage text. Missing required arguments, invalid conversions, too many arguments, and unterminated quotes produce `GodecoCommandResult.Status.ERROR`.

## Choices and suggestions

Choices restrict accepted input:

```gdscript
var quality := GodecoCommandArgument.new(&"quality")
quality.set_choices(PackedStringArray(["low", "medium", "high"]))
```

Static suggestions do not restrict input:

```gdscript
var path := GodecoCommandArgument.new(&"path")
path.set_suggestions(PackedStringArray(["res://player.tscn"]))
```

Dynamic providers return `PackedStringArray` and receive `GodecoCommandCall`:

```gdscript
var target := GodecoCommandArgument.new(&"target")
target.set_suggestion_provider(_suggest_targets)

func _suggest_targets(invocation: GodecoCommandCall) -> PackedStringArray:
	return PackedStringArray(["friend", "guild"])
```

An optional argument with choices needs a valid fallback. If no fallback is supplied, the converter default must match one allowed choice; otherwise execution reports an invalid default instead of continuing.

## Quote and vector syntax

The parser splits on spaces and tabs and keeps double- or single-quoted spans together. Quote values that contain spaces, including vectors:

```text
set_position "(1, 2, 3)"
say 'Hello world'
```

A vector with fewer or extra components is invalid. Vector values accept an optional surrounding pair of parentheses, so `"(1, 2, 3)"` and `"1,2,3"` both represent the components of a Vector3.

Unterminated quotes return an execution error.
