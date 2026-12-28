class_name GodecoCommandIntType
extends GodecoCommandType

## Converts valid integer tokens into [int] values.
## Example: [code]GodecoCommandArgument.new(&"count", GodecoCommandIntType.new())[/code].

## Parses an integer token.
func parse_token(
	token: String,
	_config: GodecoCommandsConfig,
) -> GodecoCommandTypeResult:
	if not token.is_valid_int():
		return GodecoCommandTypeResult.new(false, null, "Expected an integer.")
	return GodecoCommandTypeResult.new(true, token.to_int())


## Returns the usage label for integer values.
func get_type_name() -> String:
	return "int"


## Returns [code]0[/code], the default integer value.
func get_default_value() -> Variant:
	return 0
