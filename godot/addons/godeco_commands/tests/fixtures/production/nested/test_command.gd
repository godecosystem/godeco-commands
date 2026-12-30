extends GodecoCommandProvider

## Test provider discovered recursively from a nested production folder.
## Example: the probe expects `nested_command` to return the text `nested`.


## Creates the nested test command.
func get_commands(_commander: GodecoCommander) -> Array[GodecoCommand]:
	return [
		GodecoCommand.new(&"nested_command").set_callback(_run),
		GodecoCommand.new(&"second_nested_command").set_callback(_run),
	]


## Returns a stable marker used by the recursive-scan probe.
func _run(_context: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new("nested")
