class_name GodecoTestUppercaseType
extends GodecoCommandType

## Test converter proving that projects can provide their own command argument types.
## Example: [code]GodecoCommandArgument.new(&"value", GodecoTestUppercaseType.new())[/code].

## Converts any token to uppercase text.
func parse_token(
	token: String,
	_config: GodecoCommandsConfig,
) -> GodecoCommandTypeResult:
	return GodecoCommandTypeResult.new(true, token.to_upper())


## Returns this custom converter's usage label.
func get_type_name() -> String:
	return "uppercase text"


## Returns an empty string, the default value for this custom type.
func get_default_value() -> Variant:
	return ""
