class_name GodecoCommandCall
extends RefCounted

## Typed arguments and caller data for one command call.

## Command environment that created this invocation, when available.
var commander: GodecoCommander

## Caller-supplied data for this invocation.
var data: Dictionary = {}

## Argument values, already coerced to their declared argument types.
var arguments: Dictionary[StringName, Variant] = {}

## Names of arguments explicitly supplied by the caller, excluding omitted optional arguments.
var provided_arguments: Dictionary[StringName, bool] = {}


## Creates call state with optional caller data and originating commander.
func _init(
	data: Dictionary = {},
	origin_context: GodecoCommander = null,
) -> void:
	self.data = data
	commander = origin_context


## Stores a typed argument value and records whether the caller supplied it.
func set_arg(argument_name: StringName, value: Variant, was_provided: bool = true) -> void:
	arguments[argument_name] = value
	if was_provided:
		provided_arguments[argument_name] = true
	else:
		provided_arguments.erase(argument_name)


## Returns whether [param argument_name] has a value in this invocation.
func has_arg(argument_name: StringName) -> bool:
	return arguments.has(argument_name)


## Returns whether [param argument_name] was explicitly supplied by the caller.
func was_provided(argument_name: StringName) -> bool:
	return provided_arguments.has(argument_name)


## Returns an argument value or [param fallback] when the argument has no value.
func get_arg(argument_name: StringName, fallback: Variant = null) -> Variant:
	return arguments.get(argument_name, fallback)
