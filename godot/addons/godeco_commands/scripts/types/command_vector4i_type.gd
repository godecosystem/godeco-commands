class_name GodecoCommandVector4iType
extends GodecoCommandVectorType

## Converts four integer components into [Vector4i].
## Example: [code]GodecoCommandArgument.new(&"cell", GodecoCommandVector4iType.new())[/code].

## Creates the configured four-component integer vector type.
func _init() -> void:
	super(4, true, "vec4i")


## Creates a [Vector4i] value from parsed components.
func _create_value(components: PackedFloat64Array) -> Variant:
	return Vector4i(
		int(components[0]),
		int(components[1]),
		int(components[2]),
		int(components[3]),
	)
