---
title: Custom argument types
description: Add project-specific converters for command arguments.
---

Extend `GodecoCommandType` to convert project-specific text into typed argument values.

## Implement a converter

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

Pass the converter to an argument:

```gdscript
var argument := GodecoCommandArgument.new(
	&"value",
	UppercaseType.new(),
)
```

## Required methods

| Method | Contract |
| --- | --- |
| `parse_token(token, config) -> GodecoCommandTypeResult` | Convert or reject one token and return a useful error on failure |
| `get_type_name() -> String` | Short label used in usage and validation errors |
| `get_default_value() -> Variant` | Value used by an optional argument when no fallback is supplied |

Create success and failure results with `GodecoCommandTypeResult`:

```gdscript
GodecoCommandTypeResult.new(true, parsed_value)
GodecoCommandTypeResult.new(false, null, "Expected a valid player ID.")
```

The type result's `value` may be `null`, even on success, if that is valid for the custom domain. Failed parsing should provide an error message.

## Built-in converters

Use the built-in classes instead of reimplementing common values:

- `GodecoCommandBoolType`
- `GodecoCommandIntType`
- `GodecoCommandFloatType`
- `GodecoCommandStringType`
- `GodecoCommandStringNameType`
- `GodecoCommandVector2Type`
- `GodecoCommandVector2iType`
- `GodecoCommandVector3Type`
- `GodecoCommandVector3iType`
- `GodecoCommandVector4Type`
- `GodecoCommandVector4iType`
- `GodecoCommandColorType`

Boolean parsing uses the active `GodecoCommandsConfig` token arrays. It is case-insensitive.

## Optional custom defaults

For an optional argument, the framework first uses an explicit fallback and otherwise calls `get_default_value()`.

If the argument has choices, the fallback or type default must be accepted. Otherwise execution returns an invalid-default error. Parse the default with the same `parse_token()` contract before relying on it.
