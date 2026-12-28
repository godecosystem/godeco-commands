extends Node

var _failures: PackedStringArray = []
var _received_data: Dictionary = {}
var _origin_context: GodecoCommander


func _ready() -> void:
	var chat_config: GodecoCommandsConfig = GodecoCommandsConfig.new()
	chat_config.input_prefix = "/"
	chat_config.command_paths = []
	var chat: GodecoCommander = GodecoCommander.new(chat_config)
	var debug_config: GodecoCommandsConfig = GodecoCommandsConfig.new()
	debug_config.command_paths = []
	var debug: GodecoCommander = GodecoCommander.new(debug_config)
	var chat_command: GodecoCommand = GodecoCommand.new(&"help").set_callback(_chat_help)
	var debug_command: GodecoCommand = GodecoCommand.new(&"help").set_callback(_debug_help)
	_check(chat.register_command(chat_command) == OK, "register chat command")
	_check(debug.register_command(debug_command) == OK, "register same name in another context")
	_check(debug.execute("help").message == "debug", "unprefixed context executes independently")

	_check(not chat.is_command("hello"), "ordinary text is not a command")
	_check(not chat.is_command(" /help"), "prefix must start input")
	_check(chat.is_command("/") and not chat.execute("/").is_ok(), "prefix alone is an error")
	_check(chat.is_command("/unknown") and not chat.execute("/unknown").is_ok(), "unknown prefixed command is handled")
	_check(chat.execute("/help", {"sender": 42}).message == "chat", "prefixed command executes")
	_check(_received_data.get("sender") == 42, "caller data reaches the invocation")
	_check(_origin_context == chat, "invocation exposes its originating context")
	_check(not chat.execute("help").is_ok(), "direct execution enforces prefix")
	var structured: GodecoCommandResult = GodecoCommandResult.new(
		"ok", GodecoCommandResult.Status.OK, GodecoCommandResult.Format.PLAIN_TEXT, {"count": 2},
	)
	_check(structured.data is Dictionary and structured.data["count"] == 2, "results can carry structured data")
	_check(not chat.execute("/help \"unfinished").is_ok(), "unterminated quotes are rejected")
	var restricted: GodecoCommand = GodecoCommand.new(&"restricted")
	restricted.add_argument(GodecoCommandArgument.new(&"value").set_choices(["fast", "slow"]).set_optional())
	restricted.set_callback(_debug_help)
	_check(chat.register_command(restricted) == OK, "register optional choice")
	_check(not chat.execute("/restricted").is_ok(), "an invalid type default is rejected")
	_check(chat.execute("/restricted fast").is_ok(), "an explicitly supplied choice is accepted")

	var suggestor: GodecoCommandsSuggestor = GodecoCommandsSuggestor.new(chat)
	_check(suggestor.get_suggestions_at("he", 2).is_empty(), "suggestions require prefix")
	var ranges: Array[Vector2i] = []
	var candidates: PackedStringArray = suggestor.get_suggestions_at("/he trailing", 3, -1, ranges)
	_check(candidates.has("help") and ranges == [Vector2i(1, 3)], "suggestion range includes prefix offset")
	var edit: GodecoCommandSuggestionEdit = suggestor.apply_suggestion_at("/he trailing", "help", 3)
	_check(edit != null and edit.text == "/help trailing" and edit.position == 5, "completion preserves prefix and later text")
	var tell: GodecoCommand = GodecoCommand.new(&"tell").set_callback(_debug_help)
	tell.add_argument(GodecoCommandArgument.new(&"target").set_suggestion_provider(_suggest_people))
	_check(chat.register_command(tell) == OK, "register dynamic suggestions")
	var people: PackedStringArray = suggestor.get_suggestions_at("/tell ", 6, -1, [], {"sender": 42})
	_check(people.has("friend") and _origin_context == chat, "suggestions receive caller data and context")

	var owned: GodecoCommand = GodecoCommand.new(&"owned").set_callback(_debug_help)
	_check(debug.register_command(owned) == OK, "register command")
	_check(debug.remove_command(&"owned") == OK, "explicit command cleanup")
	_check(debug.remove_command(&"help") == OK and debug.get_command(&"help") == null, "command removal")
	_check(chat.execute("/help").message == "chat", "removing one context command does not affect another")

	var managed: GodecoCommander = GodecoCommander.new_global(&"contexts_probe")
	_check(managed != null, "creates named context")
	if managed != null:
		_check(GodecoCommander.remove_global(&"contexts_probe") == OK, "removes named context")
		_check(not managed.execute("help").is_ok(), "removed context cannot execute")

	if _failures.is_empty():
		print("GODECO_COMMANDS_CONTEXTS_PROBE_PASSED")
		get_tree().quit(0)
		return
	for failure: String in _failures:
		push_error("Godeco Commands contexts probe: %s" % failure)
	get_tree().quit(1)


func _chat_help(invocation: GodecoCommandCall) -> GodecoCommandResult:
	_received_data = invocation.data
	_origin_context = invocation.commander
	return GodecoCommandResult.new("chat")


func _debug_help(_invocation: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new("debug")


func _suggest_people(invocation: GodecoCommandCall) -> PackedStringArray:
	_origin_context = invocation.commander
	return ["friend"] if invocation.data.get("sender") == 42 else []


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
