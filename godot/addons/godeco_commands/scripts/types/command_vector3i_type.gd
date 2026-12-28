class_name GodecoCommandVector3iType
extends GodecoCommandVectorType

## Converts three integer components into [Vector3i].
## Example: [code]GodecoCommandArgument.new(&"cell", GodecoCommandVector3iType.new())[/code].

## Creates the configured three-component integer vector type.
func _init() -> void:
	super(3, true, "vec3i")


## Creates a [Vector3i] value from parsed components.
func _create_value(components: PackedFloat64Array) -> Variant:
	return Vector3i(int(components[0]), int(components[1]), int(components[2]))
