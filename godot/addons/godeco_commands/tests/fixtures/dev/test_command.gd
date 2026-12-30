extends GodecoCommandProvider

## Test provider discovered only from the development command folder.
## Example: the probe expects `dev_command` to return the text `dev`.


## Creates the test-only dev command.
func get_commands(_commander: GodecoCommander) -> Array[GodecoCommand]:
	return [GodecoCommand.new(&"dev_command").set_callback(_run)]


## Returns a stable marker used by the provider-discovery probe.
func _run(_context: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new("dev")
