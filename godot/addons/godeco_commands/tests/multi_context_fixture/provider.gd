extends GodecoCommandProvider


func get_commands(context: GodecoCommander) -> Array[GodecoCommand]:
	var commands: Array[GodecoCommand] = []
	if context != null:
		commands.append(GodecoCommand.new(&"discovered").set_callback(_run))
		if GodecoCommander.get_global(&"custom") == context:
			commands.append(GodecoCommand.new(&"global_visible").set_callback(_run))
	return commands


func _run(_context: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new("discovered")
