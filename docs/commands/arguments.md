---
title: Arguments
description: Parse typed positional command arguments, choices, defaults, and variadic values.
---

## Add typed arguments

Add arguments when a command needs extra details after its name—such as a number (`repeat 3`), a player name (`kick Ada`), or a position (`tp "(1, 2, 3)"`). Create each argument with `GodecoCommandArgument.new(name, type)`. If you leave out `type`, the argument accepts plain text as a `String`.

```gdscript
var count := GodecoCommandArgument.new(&"count", GodecoCommandIntType.new())
count.set_description("Number of times to repeat.")

var command := GodecoCommand.new(&"repeat")
command.add_argument(count)
command.set_callback(_repeat)

func _repeat(call: GodecoCommandCall) -> GodecoCommandResult:
	var repeat_count: int = int(call.get_arg(&"count", 0))
	return GodecoCommandResult.new("Repeated %d times." % repeat_count)
```

## Built-in argument types

When players type a command like `tp "(1, 2, 3)"` or `godmode true`, Godot receives everything as a plain `String`. Built-in argument types convert that text into real Godot values (`int`, `float`, `bool`, `Vector3`, `Color`, and more) before your command function runs. They also catch bad input automatically and return a clear error message with a usage hint, so you do not have to repeat parsing and validation code in every command.

| Converter class | Usage label | Converted Godot type |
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

- **Strings** accept any text value.
- **Integers and floats** accept standard Godot numbers.
- **Booleans** match the case-insensitive words configured in `true_tokens` and `false_tokens` on your `GodecoCommandsConfig`.
- **Colors** accept Godot color names (such as `red` or `cornflowerblue`) and hex codes (such as `#ff00aa`).

## Custom argument types

If your game needs a special format—such as an item ID, a faction code, or normalized uppercase text—extend `GodecoCommandType` and pass it to `GodecoCommandArgument.new()`:

```gdscript title="res://scripts/uppercase_type.gd"
class_name UppercaseType
extends GodecoCommandType

func parse_token(token: String, _config: GodecoCommandsConfig) -> GodecoCommandTypeResult:
	return GodecoCommandTypeResult.new(true, token.to_upper())

func get_type_name() -> String:
	return "uppercase text"

func get_default_value() -> Variant:
	return ""
```

```gdscript
var code := GodecoCommandArgument.new(&"code", UppercaseType.new())
```

See [Custom Argument Types](../advanced/custom-types.md) for the full converter guide and error-handling details.

## Optional arguments

An **optional argument** is a value the player is allowed to leave out when typing a command. If the player omits it, the command uses the fallback value you provide instead of returning a missing-argument error.

Call `set_optional(true, fallback)` on the argument. If you leave `fallback` empty, the argument uses its converter's default value (for example, `0` for `int` or `""` for `String`):

```gdscript
var limit := GodecoCommandArgument.new(&"limit", GodecoCommandIntType.new())
limit.set_optional(true, "30")

var command := GodecoCommand.new(&"spawn_limit")
command.add_argument(limit)
command.set_callback(_set_limit)

func _set_limit(call: GodecoCommandCall) -> GodecoCommandResult:
	var value: int = int(call.get_arg(&"limit", 30))
	return GodecoCommandResult.new("Limit set to %d." % value)
```

Running `spawn_limit 50` uses `50`, while running `spawn_limit` with no number falls back to `30`.

## Variadic arguments

A **variadic argument** collects every remaining word the player types at the end of a command into an `Array`. This is useful when a command can take one or many items—such as kicking several players or sending a multi-word message without quotes.

Call `set_variadic()` on the final argument of a command:

```gdscript
var names := GodecoCommandArgument.new(&"names")
names.set_variadic()

var command := GodecoCommand.new(&"invite")
command.add_argument(names)
command.set_callback(_invite)

func _invite(call: GodecoCommandCall) -> GodecoCommandResult:
	var invited: Array = call.get_arg(&"names", [])
	return GodecoCommandResult.new("Invited: %s" % ", ".join(invited))
```

Running `invite Ada Ben Cleo` passes `["Ada", "Ben", "Cleo"]` as the `names` argument.

> [!NOTE]
> Missing required arguments, values that cannot be converted, extra trailing words, and unclosed quotes all return a `GodecoCommandResult` with `Status.ERROR` and a `Usage: ...` hint in the error message.

## Choices and suggestions

Use **choices** when you want to restrict input to a fixed list of values. Choices also show up in autocomplete automatically:

```gdscript
var quality := GodecoCommandArgument.new(&"quality")
quality.set_choices(PackedStringArray(["low", "medium", "high"]))
```

Use **suggestions** when you want to offer autocomplete hints without blocking other values:

```gdscript
var path := GodecoCommandArgument.new(&"path")
path.set_suggestions(PackedStringArray(["res://player.tscn"]))
```

When suggestions depend on live game state—such as online players or nearby items—pass a named function to `set_suggestion_provider()`. It receives a `GodecoCommandCall` and must return a `PackedStringArray`:

```gdscript
var target := GodecoCommandArgument.new(&"target")
target.set_suggestion_provider(_suggest_targets)

func _suggest_targets(_call: GodecoCommandCall) -> PackedStringArray:
	return PackedStringArray(["friend", "guild"])
```

> [!WARNING]
> If an argument is both optional and has allowed choices, its fallback value (or the converter's default if you omit the fallback) must be one of those allowed choices. Otherwise, running the command returns an invalid-default error.

## Quotes and vectors

Arguments are split at spaces and tabs. Wrap any value that contains spaces in single or double quotes so it stays together as one argument:

```text
set_position "(1, 2, 3)"
say 'Hello world'
```

Vector arguments accept values with or without parentheses—both `"(1, 2, 3)"` and `"1,2,3"` parse as `Vector3(1, 2, 3)`. Supplying too few or too many numbers, or leaving an opening quote unclosed, returns an error result.
