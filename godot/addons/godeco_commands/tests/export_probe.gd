extends SceneTree


func _initialize() -> void:
	var context: GodecoCommander = GodecoCommander.new()
	if context.get_command(&"help") == null or not context.execute("help").is_ok():
		push_error("Godeco Commands: provider discovery failed in the exported pack.")
		quit(1)
		return

	var config: GodecoCommandsConfig = GodecoCommandsConfig.new()
	config.command_paths = [
		"res://missing-export-probe-directory",
		GodecoCommandsConfig.DEFAULT_PRODUCTION_PATH,
	]
	var configured: GodecoCommander = GodecoCommander.new(config)
	if configured.get_command(&"help") == null or not configured.execute("help").is_ok():
		push_error("Godeco Commands: provider discovery after a missing directory failed in the exported pack.")
		quit(1)
		return
	print("GODECO_COMMANDS_EXPORT_PROBE_PASSED")
	quit(0)
