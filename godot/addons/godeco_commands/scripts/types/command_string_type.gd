class_name GodecoCommandStringType
extends GodecoCommandType

## Preserves command-line tokens as strings.
## Example: [code]GodecoCommandArgument.new(&"message", GodecoCommandStringType.new())[/code].

## Accepts any token as a string.
func parse_token(
	token: String,
	_config: GodecoCommandsConfig,
) -> GodecoCommandTypeResult:
	return GodecoCommandTypeResult.new(true, token)


## Returns the usage label for string values.
func get_type_name() -> String:
	return "string"


## Returns an empty string, the default string value.
func get_default_value() -> Variant:
	return ""
