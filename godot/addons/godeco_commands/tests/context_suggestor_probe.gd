extends SceneTree

var _failures: PackedStringArray = []
var _provider_calls: int = 0


func _initialize() -> void:
	var config: GodecoCommandsConfig = GodecoCommandsConfig.new()
	config.input_prefix = "::"
	config.command_paths = []
	var context: GodecoCommander = GodecoCommander.new(config)
	var command: GodecoCommand = GodecoCommand.new(&"paint")
	command.add_argument(GodecoCommandArgument.new(&"color").set_suggestion_provider(_choices))
	command.set_callback(_callback)
	_check(context.register_command(command) == OK, "register command")
	var other_config: GodecoCommandsConfig = GodecoCommandsConfig.new()
	other_config.command_paths = []
	var other: GodecoCommander = GodecoCommander.new(other_config)
	var other_command: GodecoCommand = GodecoCommand.new(&"paint")
	other_command.set_callback(_callback)
	_check(other.register_command(other_command) == OK, "register isolated command")
	var other_only: GodecoCommand = GodecoCommand.new(&"other")
	other_only.set_callback(_callback)
	_check(other.register_command(other_only) == OK, "register isolated command name")

	var suggestor: GodecoCommandsSuggestor = GodecoCommandsSuggestor.new(context)
	var other_suggestor: GodecoCommandsSuggestor = GodecoCommandsSuggestor.new(other)
	var span: Array[Vector2i] = []
	_check(suggestor.get_suggested_commands("").size() == 1, "commands use the supplied registry")
	_check(other_suggestor.get_suggested_commands("").size() == 2, "registries are isolated")
	_check(suggestor.get_suggestions_at("paint", 5, -1, span).is_empty() and span.is_empty(), "missing prefix")
	_check(suggestor.get_suggestions_at(":paint", 6, -1, span).is_empty(), "partial prefix")
	_check(suggestor.get_suggestions_at(" ::paint", 8, -1, span).is_empty(), "prefix must start input")
	_check(suggestor.get_suggestions_at("::paint", 1, -1, span).is_empty(), "caret inside prefix")
	var candidates: PackedStringArray = suggestor.get_suggestions_at("::", 2, -1, span)
	_check(candidates.has("paint") and span == [Vector2i(2, 2)], "prefix alone suggests names")
	var edit: GodecoCommandSuggestionEdit = suggestor.apply_suggestion_at("::", "paint", 2)
	_check(edit != null and edit.text == "::paint " and edit.position == 8, "context command spacing")

	var text: String = "::paint \"No Li\" tail"
	var caret: int = text.find(" tail")
	candidates = suggestor.get_suggestions_at(text, caret, -1, span)
	_check(candidates.has("No Limit") and span == [Vector2i(8, 15)], "prefixed argument span")
	_check(_provider_calls == 1, "provider called once")
	candidates.clear()
	edit = suggestor.apply_suggestion_at(text, "No Limit", caret)
	_check(
		edit != null and edit.text == "::paint \"No Limit\" tail" and edit.position == 18,
		"cached selection preserves prefix and suffix",
	)
	_check(_provider_calls == 1, "applying candidate does not call provider")
	_check(suggestor.apply_suggestion_at(text + "!", "No Limit", caret) == null, "stale text rejected")
	_check(suggestor.apply_suggestion_at(text, "No Limit", caret - 1) == null, "stale caret rejected")
	_check(suggestor.apply_suggestion_at(text, "unknown", caret) == null, "unreturned candidate rejected")
	suggestor.get_suggestions_at(text, caret, 0, span)
	_check(span.is_empty(), "zero limit clears range")
	_check(suggestor.apply_suggestion_at(text, "No Limit", caret) == null, "empty query invalidates cache")

	candidates = suggestor.get_suggestions_at("::paint true", 4, -1, span)
	_check(candidates.has("paint") and span == [Vector2i(2, 7)], "command replacement span mid-input")
	edit = suggestor.apply_suggestion_at("::paint true", "paint", 4)
	_check(edit != null and edit.text == "::paint true" and edit.position == 7, "following input preserved")
	candidates = other_suggestor.get_suggestions_at("pa", 2, -1, span)
	_check(candidates.has("paint") and span == [Vector2i(0, 2)], "empty prefix keeps old behavior")
	edit = other_suggestor.apply_suggestion_at("pa", "paint", 2)
	_check(edit != null and edit.text == "paint", "spacing uses the selected context's command")
	_check(other_suggestor.get_suggestions_at("", 0, -1, span).has("paint"), "empty input without prefix")
	var toggle: GodecoCommand = GodecoCommand.new(&"toggle")
	toggle.add_argument(GodecoCommandArgument.new(&"value", GodecoCommandBoolType.new()))
	toggle.set_callback(_callback)
	_check(context.register_command(toggle) == OK, "register Boolean command")
	config.true_tokens = ["enabled"]
	config.false_tokens = ["disabled"]
	candidates = suggestor.get_suggestions_at("::toggle ", 9)
	_check(candidates.has("enabled") and not candidates.has("true"), "suggestions use context configuration")
	config.input_prefix = String.chr(0x00e9) + "/"
	var unicode_text: String = config.input_prefix + "pa tail"
	candidates = suggestor.get_suggestions_at(unicode_text, 4, -1, span)
	_check(candidates.has("paint") and span == [Vector2i(2, 4)], "Unicode prefix uses character offsets")
	edit = suggestor.apply_suggestion_at(unicode_text, "paint", 4)
	_check(edit != null and edit.text == config.input_prefix + "paint tail" and edit.position == 7, "Unicode prefix edit")
	config.input_prefix = "::"
	suggestor.get_suggestions_at("::", 2)
	config.input_prefix = "!"
	_check(suggestor.apply_suggestion_at("::", "paint", 2) == null, "changed prefix rejects stale selection")

	var help_path: String = "res://addons/godeco_commands/commands/production/help.gd"
	var help_provider: GodecoCommandProvider = (load(help_path) as GDScript).new()
	_check(context.register_command(help_provider.get_commands(context)[0]) == OK, "register help")
	_check(other.register_command(help_provider.get_commands(other)[0]) == OK, "register isolated help")
	candidates = suggestor.get_suggestions_at("!help pa", 8)
	_check(candidates.has("paint") and not candidates.has("other"), "help suggests matching commands in its registry")
	edit = suggestor.apply_suggestion_at("!help pa", "paint", 8)
	_check(edit != null and edit.text == "!help paint", "help suggestion completes its argument")
	candidates = other_suggestor.get_suggestions_at("help ", 5)
	_check(candidates.has("other") and candidates.has("?") and not candidates.has("toggle"), "help suggests names and aliases from its own registry")
	var late_command: GodecoCommand = GodecoCommand.new(&"late")
	late_command.set_callback(_callback)
	_check(other.register_command(late_command) == OK, "register command after help")
	_check(other_suggestor.get_suggestions_at("help la", 7).has("late"), "help suggestions include new commands")
	_check(other.remove_command(&"late") == OK, "remove command after help")
	_check(not other_suggestor.get_suggestions_at("help la", 7).has("late"), "help suggestions exclude removed commands")
	var unknown: GodecoCommandResult = other.execute("help missing")
	_check(not unknown.is_ok() and unknown.message.contains("Unknown command"), "unknown help arguments retain their error")

	if _failures.is_empty():
		print("GODECO_CONTEXT_SUGGESTOR_PROBE_PASSED")
		quit(0)
		return
	for failure: String in _failures:
		push_error("Context suggestor probe: %s" % failure)
	quit(1)


func _choices(_context: GodecoCommandCall) -> PackedStringArray:
	_provider_calls += 1
	return ["No Limit"]


func _callback(_context: GodecoCommandCall) -> void:
	pass


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures.append(description)
