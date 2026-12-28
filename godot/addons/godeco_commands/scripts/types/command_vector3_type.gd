class_name GodecoCommandVector3Type
extends GodecoCommandVectorType

## Converts three floating-point components into [Vector3].
## Example: [code]GodecoCommandArgument.new(&"position", GodecoCommandVector3Type.new())[/code].

## Creates the configured three-component vector type.
func _init() -> void:
	super(3, false, "vec3")


## Creates a [Vector3] value from parsed components.
func _create_value(components: PackedFloat64Array) -> Variant:
	return Vector3(components[0], components[1], components[2])
