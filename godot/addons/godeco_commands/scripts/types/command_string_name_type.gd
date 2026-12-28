class_name GodecoCommandStringNameType
extends GodecoCommandType

## Converts command-line tokens into [StringName] values.
## Example: [code]GodecoCommandArgument.new(&"command", GodecoCommandStringNameType.new())[/code].

## Parses a token as a [StringName].
func parse_token(
	token: String,
	_config: GodecoCommandsConfig,
) -> GodecoCommandTypeResult:
	return GodecoCommandTypeResult.new(true, StringName(token))


## Returns the usage label for [StringName] values.
func get_type_name() -> String:
	return "name"


## Returns an empty [StringName], the default value.
func get_default_value() -> Variant:
	return StringName("")
