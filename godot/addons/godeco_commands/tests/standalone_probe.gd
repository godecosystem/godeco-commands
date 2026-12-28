extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var config: GodecoCommandsConfig = GodecoCommandsConfig.new()
	config.input_prefix = "/"
	var context: GodecoCommander = GodecoCommander.new(config)
	var command: GodecoCommand = GodecoCommand.new(&"hello").set_callback(_hello)
	if context.register_command(command) != OK or context.execute("/hello").message != "hello":
		push_error("Godeco Commands: standalone execution failed.")
		quit(1)
		return
	if context.get_command(&"help") == null:
		push_error("Godeco Commands: standalone configured providers were not loaded.")
		quit(1)
		return
	print("GODECO_COMMANDS_STANDALONE_PROBE_PASSED")
	quit(0)


func _hello(_invocation: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new("hello")
