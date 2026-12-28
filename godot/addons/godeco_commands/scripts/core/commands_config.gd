class_name GodecoCommandsConfig
extends Resource

## Resource configuring provider discovery and token vocabulary for Boolean arguments.
## Example: set [member command_paths] to a production-only folder to omit development commands.

## Default directory containing built-in and project production command providers.
const DEFAULT_PRODUCTION_PATH: String = "res://addons/godeco_commands/commands/production"

## Optional directory containing development-only providers.
const DEFAULT_DEV_PATH: String = "res://addons/godeco_commands/commands/dev"

## Directories recursively scanned, in order, for command scripts.
@export_dir var command_paths: Array[String] = [DEFAULT_PRODUCTION_PATH, DEFAULT_DEV_PATH]

## Prefix required for a submission to be interpreted as a command; empty accepts all nonblank input.
@export var input_prefix: String = ""

## Case-insensitive values that coerce to [code]true[/code] for Boolean arguments.
@export var true_tokens: PackedStringArray = ["true", "yes", "on", "1"]

## Case-insensitive values that coerce to [code]false[/code] for Boolean arguments.
@export var false_tokens: PackedStringArray = ["false", "no", "off", "0"]
