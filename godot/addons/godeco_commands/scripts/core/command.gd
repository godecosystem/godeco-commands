class_name GodecoCommand
extends RefCounted

## Command metadata, argument definitions, and the callback that handles one invocation.
## Example: `command.execute(GodecoCommandCall.new())` invokes a command with no arguments.

## Canonical name used to register and display the command.
var name: StringName

## Description shown by help or another UI.
var description: String = ""

## Alternate names that resolve to this command.
var aliases: Array[StringName] = []

## Positional arguments parsed before the callback is called.
var arguments: Array[GodecoCommandArgument] = []

## Callback invoked with the prepared command context.
var callback: Callable


## Creates a command definition with [param command_name] as its canonical name.
func _init(command_name: StringName) -> void:
	name = command_name


## Sets the command description and returns this command for method chaining.
func set_description(value: String) -> GodecoCommand:
	description = value
	return self


## Sets command aliases and returns this command for method chaining.
func set_aliases(values: Array[StringName]) -> GodecoCommand:
	aliases = values
	return self


## Appends a positional argument and returns this command for method chaining.
func add_argument(argument: GodecoCommandArgument) -> GodecoCommand:
	arguments.append(argument)
	return self


## Sets the callback called after arguments have been parsed and validated.
## The callback must accept one [GodecoCommandCall] and may return a [GodecoCommandResult]
## or nothing for a successful command without output.
func set_callback(value: Callable) -> GodecoCommand:
	callback = value
	return self


## Invokes the callback with already prepared, typed arguments in [param context].
## Direct callers are responsible for preparing the invocation; use [method GodecoCommander.execute]
## to parse and validate a command-line string.
func execute(context: GodecoCommandCall) -> GodecoCommandResult:
	if context == null:
		push_error("Godeco Commands: command execution requires a context.")
		return GodecoCommandResult.new(
			"Command context is unavailable.",
			GodecoCommandResult.Status.ERROR,
		)
	if not callback.is_valid() or callback.get_argument_count() != 1:
		push_error("Godeco Commands: command '%s' has an invalid callback." % name)
		return GodecoCommandResult.new(
			"Command callback is invalid.",
			GodecoCommandResult.Status.ERROR,
		)

	var result: Variant = callback.call(context)
	if result == null:
		return GodecoCommandResult.new()
	if result is GodecoCommandResult:
		return result
	push_error("Godeco Commands: command '%s' must return a GodecoCommandResult or null." % name)
	return GodecoCommandResult.new(
		"Command callback returned an invalid result.",
		GodecoCommandResult.Status.ERROR,
	)

## Returns this command's usage string, including its positional argument forms.
func get_usage() -> String:
	var parts: PackedStringArray = [String(name)]
	for argument: GodecoCommandArgument in arguments:
		parts.append(argument.get_usage_string())
	return " ".join(parts)


## Returns the number of required arguments, excluding variadic arguments.
func get_required_argument_count() -> int:
	var count: int = 0
	for argument: GodecoCommandArgument in arguments:
		if not argument.optional and not argument.variadic:
			count += 1
	return count
