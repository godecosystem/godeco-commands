class_name GodecoCommandType
extends RefCounted

## Base class for converting one command-line token into a typed value.
## Example: extend this class to parse a project-specific value, then pass it to GodecoCommandArgument.

## Parses [param token] using the active configuration.
## Subclasses should return a failed result with a useful message when conversion is not possible.
func parse_token(
	_token: String,
	_config: GodecoCommandsConfig,
) -> GodecoCommandTypeResult:
	return GodecoCommandTypeResult.new(false, null, "This command argument type has no parser.")


## Returns the short type label used in command usage and validation errors.
func get_type_name() -> String:
	return "value"


## Returns the value used when an optional argument has no explicit fallback.
func get_default_value() -> Variant:
	return null
