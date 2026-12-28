class_name GodecoCommandVectorType
extends GodecoCommandType

## Shared numeric token parsing for the built-in vector argument types.
## Example: [code]GodecoCommandVector3Type.new()[/code] parses three comma-separated components.

## Number of components required in the parsed vector.
var component_count: int

## Whether each component must be written as an integer.
var integer_components: bool

## Usage label identifying the concrete vector type.
var display_name: String


## Configures the component count, integer policy, and usage label for a vector type.
func _init(
	required_component_count: int,
	requires_integer_components: bool,
	type_display_name: String,
) -> void:
	component_count = required_component_count
	integer_components = requires_integer_components
	display_name = type_display_name


## Parses numeric components and converts them to the concrete vector value.
func parse_token(
	token: String,
	_config: GodecoCommandsConfig,
) -> GodecoCommandTypeResult:
	var normalized: String = token.strip_edges()
	if normalized.begins_with("(") and normalized.ends_with(")"):
		normalized = normalized.substr(1, normalized.length() - 2)

	var parts: PackedStringArray = normalized.split(",", false)
	if parts.size() != component_count:
		return GodecoCommandTypeResult.new(
			false,
			null,
			"Expected %d comma-separated components." % component_count,
		)

	var components: PackedFloat64Array = []
	for part: String in parts:
		var trimmed: String = part.strip_edges()
		if integer_components:
			if not trimmed.is_valid_int():
				return GodecoCommandTypeResult.new(false, null, "Expected integer components.")
			components.append(float(trimmed.to_int()))
		else:
			if not trimmed.is_valid_float():
				return GodecoCommandTypeResult.new(false, null, "Expected numeric components.")
			components.append(trimmed.to_float())
	return GodecoCommandTypeResult.new(true, _create_value(components))


## Returns this vector type's usage label.
func get_type_name() -> String:
	return display_name


## Returns a zero vector with the configured component count.
func get_default_value() -> Variant:
	var zero_components: PackedFloat64Array = []
	zero_components.resize(component_count)
	return _create_value(zero_components)


## Converts parsed numeric components to a concrete vector value.
func _create_value(components: PackedFloat64Array) -> Variant:
	return components
