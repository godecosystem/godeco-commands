class_name GodecoCommandVector2iType
extends GodecoCommandVectorType

## Converts two integer components into [Vector2i].
## Example: [code]GodecoCommandArgument.new(&"cell", GodecoCommandVector2iType.new())[/code].

## Creates the configured two-component integer vector type.
func _init() -> void:
	super(2, true, "vec2i")


## Creates a [Vector2i] value from parsed components.
func _create_value(components: PackedFloat64Array) -> Variant:
	return Vector2i(int(components[0]), int(components[1]))
