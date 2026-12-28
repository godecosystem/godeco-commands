class_name GodecoCommandVector4Type
extends GodecoCommandVectorType

## Converts four floating-point components into [Vector4].
## Example: [code]GodecoCommandArgument.new(&"color", GodecoCommandVector4Type.new())[/code].

## Creates the configured four-component vector type.
func _init() -> void:
	super(4, false, "vec4")


## Creates a [Vector4] value from parsed components.
func _create_value(components: PackedFloat64Array) -> Variant:
	return Vector4(components[0], components[1], components[2], components[3])
