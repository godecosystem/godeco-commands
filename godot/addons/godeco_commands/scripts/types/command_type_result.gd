class_name GodecoCommandTypeResult
extends RefCounted

## Result of parsing one command-line token as a typed argument value.
## Example: [code]GodecoCommandTypeResult.new(true, parsed_value)[/code] indicates success.

## Whether parsing succeeded.
var succeeded: bool

## Parsed value, which may be [code]null[/code] when that is a valid result.
var value: Variant

## Explanation to show when parsing failed.
var error_message: String


## Creates a parse result with a success state, optional parsed value, and optional error message.
func _init(
	parse_succeeded: bool,
	parsed_value: Variant = null,
	parse_error: String = "",
) -> void:
	succeeded = parse_succeeded
	value = parsed_value
	error_message = parse_error
