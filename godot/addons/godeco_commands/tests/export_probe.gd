extends SceneTree


func _initialize() -> void:
	var context: GodecoCommander = GodecoCommander.new()
	if context.get_command(&"help") == null or not context.execute("help").is_ok():
		push_error("Godeco Commands: provider discovery failed in the exported pack.")
		quit(1)
		return
	print("GODECO_COMMANDS_EXPORT_PROBE_PASSED")
	quit(0)
