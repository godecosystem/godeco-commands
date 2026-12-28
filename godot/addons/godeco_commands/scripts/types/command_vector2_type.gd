class_name GodecoCommandVector2Type
extends GodecoCommandVectorType

## Converts two floating-point components into [Vector2].
## Example: [code]GodecoCommandArgument.new(&"position", GodecoCommandVector2Type.new())[/code].

## Creates the configured two-component vector type.
func _init() -> void:
	super(2, false, "vec2")


## Creates a [Vector2] value from parsed components.
func _create_value(components: PackedFloat64Array) -> Variant:
	return Vector2(components[0], components[1])
