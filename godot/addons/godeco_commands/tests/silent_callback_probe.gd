extends Node

var _failures: PackedStringArray = []
var _void_called: bool = false
var _error_result := GodecoCommandResult.new("Expected error", GodecoCommandResult.Status.ERROR)
var _console: GodecoCommander


func _ready() -> void:
	_console = GodecoCommander.new_global(&"default")
	var null_command := GodecoCommand.new(&"probe_null").set_callback(_null_result)
	var direct_result: GodecoCommandResult = null_command.execute(GodecoCommandCall.new())
	_check(direct_result != null and direct_result.is_ok() and not direct_result.has_message(), "direct null result")

	_check(_console.register_command(null_command) == OK, "null callback command registers")
	var null_result: GodecoCommandResult = _console.execute("probe_null")
	_check(null_result != null and null_result.is_ok() and not null_result.has_message(), "registered null result")

	var void_command := GodecoCommand.new(&"probe_void").set_callback(_void_result)
	_check(_console.register_command(void_command) == OK, "void callback command registers")
	var void_result: GodecoCommandResult = _console.execute("probe_void")
	_check(_void_called and void_result != null and void_result.is_ok() and not void_result.has_message(), "void callback")

	var invalid_command := GodecoCommand.new(&"probe_invalid").set_callback(_invalid_result)
	var invalid_result: GodecoCommandResult = invalid_command.execute(GodecoCommandCall.new())
	_check(invalid_result != null and not invalid_result.is_ok(), "invalid callback result")
	var error_command := GodecoCommand.new(&"probe_error").set_callback(_error_callback)
	_check(error_command.execute(GodecoCommandCall.new()) == _error_result, "explicit error result is preserved")

	var scene: PackedScene = load("res://addons/godeco_commands/examples/console/console.tscn") as PackedScene
	var demo: PanelContainer = scene.instantiate() as PanelContainer
	demo.set("context_id", &"default")
	add_child(demo)
	var input: LineEdit = demo.get_node("%LineEdit") as LineEdit
	var output: VBoxContainer = demo.get_node("%OutputLines") as VBoxContainer
	input.text_submitted.emit("help")
	_check(output.get_child_count() > 0, "demo displays output before clearing")
	input.text_submitted.emit("clear")
	_check(output.get_child_count() == 0, "clear removes output without an error message")

	if _failures.is_empty():
		print("GODECO_CONSOLE_SILENT_CALLBACK_PROBE_PASSED")
		get_tree().quit(0)
		return
	for failure: String in _failures:
		push_error("Godeco Commands silent callback probe: %s" % failure)
	get_tree().quit(1)


func _null_result(_context: GodecoCommandCall) -> GodecoCommandResult:
	return null


func _void_result(_context: GodecoCommandCall) -> void:
	_void_called = true


func _invalid_result(_context: GodecoCommandCall) -> String:
	return "invalid"


func _error_callback(_context: GodecoCommandCall) -> GodecoCommandResult:
	return _error_result


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures.append(description)
