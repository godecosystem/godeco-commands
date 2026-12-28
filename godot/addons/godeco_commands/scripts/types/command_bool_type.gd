class_name GodecoCommandBoolType
extends GodecoCommandType

## Converts configured true and false tokens into Boolean values.
## Example: [code]GodecoCommandArgument.new(&"enabled", GodecoCommandBoolType.new())[/code].

## Parses a case-insensitive Boolean token from [param config].
func parse_token(
	token: String,
	config: GodecoCommandsConfig,
) -> GodecoCommandTypeResult:
	if _contains_token(config.true_tokens, token):
		return GodecoCommandTypeResult.new(true, true)
	if _contains_token(config.false_tokens, token):
		return GodecoCommandTypeResult.new(true, false)
	return GodecoCommandTypeResult.new(
		false,
		null,
		"Expected one of the configured true or false tokens.",
	)


## Returns the usage label for Boolean values.
func get_type_name() -> String:
	return "bool"


## Returns [code]false[/code], the default Boolean value.
func get_default_value() -> Variant:
	return false


## Checks a token against configured values without regard to letter case.
func _contains_token(tokens: PackedStringArray, token: String) -> bool:
	var lowered_token: String = token.to_lower()
	for configured_token: String in tokens:
		if configured_token.to_lower() == lowered_token:
			return true
	return false
