class_name GodecoCommandColorType
extends GodecoCommandType

## Converts Godot color names and hexadecimal color strings into [Color] values.
## Example: [code]GodecoCommandArgument.new(&"tint", GodecoCommandColorType.new())[/code].

## Fallback value that cannot be produced by a valid color string.
const _INVALID_COLOR: Color = Color(-1.0, -1.0, -1.0, -1.0)


## Parses a color name or hexadecimal color string.
func parse_token(
	token: String,
	_config: GodecoCommandsConfig,
) -> GodecoCommandTypeResult:
	var parsed_color: Color = Color.from_string(token, _INVALID_COLOR)
	if parsed_color == _INVALID_COLOR:
		return GodecoCommandTypeResult.new(false, null, "Expected a color name or hexadecimal color.")
	return GodecoCommandTypeResult.new(true, parsed_color)


## Returns the usage label for color values.
func get_type_name() -> String:
	return "color"


## Returns [constant Color.WHITE], the default color value.
func get_default_value() -> Variant:
	return Color.WHITE
