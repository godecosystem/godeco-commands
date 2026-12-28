class_name GodecoCommandFloatType
extends GodecoCommandType

## Converts valid floating-point tokens into [float] values.
## Example: [code]GodecoCommandArgument.new(&"speed", GodecoCommandFloatType.new())[/code].

## Parses a floating-point token.
func parse_token(
	token: String,
	_config: GodecoCommandsConfig,
) -> GodecoCommandTypeResult:
	if not token.is_valid_float():
		return GodecoCommandTypeResult.new(false, null, "Expected a number.")
	return GodecoCommandTypeResult.new(true, token.to_float())


## Returns the usage label for floating-point values.
func get_type_name() -> String:
	return "float"


## Returns [code]0.0[/code], the default floating-point value.
func get_default_value() -> Variant:
	return 0.0
