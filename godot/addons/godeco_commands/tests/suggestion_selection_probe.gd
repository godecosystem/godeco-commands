extends Node

var _failures: PackedStringArray = []
var _provider_calls: int = 0
var _console: GodecoCommander


func _ready() -> void:
	_console = GodecoCommander.new_global(&"default")
	var dynamic := GodecoCommand.new(&"probe_dynamic")
	dynamic.add_argument(GodecoCommandArgument.new(&"value").set_suggestion_provider(_provide_choices))
	dynamic.set_callback(_callback)
	_check(_console.register_command(dynamic) == OK, "dynamic command registers")

	var suggestor := GodecoCommandsSuggestor.new(_console)
	var span: Array[Vector2i] = []
	var text: String = "probe_dynamic \"No Li\" tail"
	var caret: int = text.find(" tail")
	var suggestions: PackedStringArray = suggestor.get_suggestions_at(text, caret, 10, span)
	_check(suggestions.has("No Limit") and span == [Vector2i(14, 21)], "one pass returns candidates and replacement range")
	_check(_provider_calls == 1, "one pass calls the dynamic provider once")
	suggestions.clear()
	var edit: GodecoCommandSuggestionEdit = suggestor.apply_suggestion_at(text, "No Limit", caret)
	_check(
		edit != null and edit.text == "probe_dynamic \"No Limit\" tail"
		and edit.position == "probe_dynamic \"No Limit\"".length(),
		"applying a cached suggestion returns text and a character position",
	)
	_check(_provider_calls == 1, "applying a cached suggestion does not call the provider")
	_check(suggestor.apply_suggestion_at(text + "!", "No Limit", caret) == null, "changed text rejects a stale selection")
	_check(suggestor.apply_suggestion_at(text, "No Limit", caret - 1) == null, "changed position rejects a stale selection")
	_check(suggestor.apply_suggestion_at(text, "not suggested", caret) == null, "unreturned suggestions are rejected")
	_check(_provider_calls == 1, "rejected selections do not call the provider")
	suggestor.get_suggestions_at(text, caret, 0, span)
	_check(span.is_empty() and _provider_calls == 1, "zero limit clears the range without invoking the provider")
	_check(suggestor.apply_suggestion_at(text, "No Limit", caret) == null, "a new empty query invalidates old suggestions")
	suggestor.get_suggestions_at("unknown ", 8, 10, span)
	_check(span.is_empty(), "missing suggestions leave no replacement range")
	var accent: String = String.chr(0x00e9)
	var unicode_text: String = "probe_dynamic " + accent + " tail\nnext line"
	var unicode_position: int = unicode_text.find(" tail")
	suggestor.get_suggestions_at(unicode_text, unicode_position)
	var unicode_edit: GodecoCommandSuggestionEdit = suggestor.apply_suggestion_at(
		unicode_text, accent + "clair", unicode_position,
	)
	_check(
		unicode_edit != null
		and unicode_edit.text == "probe_dynamic " + accent + "clair tail\nnext line"
		and unicode_edit.position == ("probe_dynamic " + accent + "clair").length(),
		"position is a character offset and later lines are preserved",
	)

	var scene: PackedScene = load("res://addons/godeco_commands/examples/console/console.tscn") as PackedScene
	var demo: PanelContainer = scene.instantiate() as PanelContainer
	demo.set("context_id", &"default")
	add_child(demo)
	var input: LineEdit = demo.get_node("%LineEdit") as LineEdit
	var box: VBoxContainer = demo.get_node("%SuggestionsVBox") as VBoxContainer
	_provider_calls = 0
	input.text = text
	input.caret_column = caret
	input.text_changed.emit(text)
	await get_tree().process_frame
	var choice: Button = _find_button(box, "No Limit")
	_check(choice != null and _provider_calls == 1, "displaying a dynamic choice invokes its provider once")
	if choice != null:
		choice.pressed.emit()
	_check(input.text == "probe_dynamic \"No Limit\" tail", "selection replaces the quoted token and preserves following text")
	_check(_provider_calls == 1, "selecting a displayed choice does not recompute suggestions")
	await get_tree().process_frame
	_check(_provider_calls == 1, "selection does not trigger a deferred suggestion refresh")

	input.text = text
	input.caret_column = caret
	input.text_changed.emit(text)
	await get_tree().process_frame
	choice = _find_button(box, "No Limit")
	var calls_before_stale_click: int = _provider_calls
	input.text = "probe_dynamic \"No Lo\" tail"
	input.caret_column = caret
	if choice != null:
		choice.pressed.emit()
	_check(input.text == "probe_dynamic \"No Lo\" tail", "stale selections do not replace changed text")
	_check(_provider_calls == calls_before_stale_click, "stale clicks do not recompute suggestions synchronously")
	await get_tree().process_frame
	_check(_provider_calls == calls_before_stale_click + 1, "changed text at the same caret refreshes suggestions")

	var command := GodecoCommand.new(&"probe_fullscreen")
	command.add_argument(GodecoCommandArgument.new(&"enabled", GodecoCommandBoolType.new()))
	command.set_callback(_callback)
	_check(_console.register_command(command) == OK, "Boolean command registers")
	input.text = "probe_full"
	input.caret_column = input.text.length()
	input.text_changed.emit(input.text)
	await get_tree().process_frame
	var command_button: Button = _find_button(box, "probe_fullscreen")
	_check(command_button != null, "command suggestion is displayed")
	if command_button != null:
		command_button.pressed.emit()
	_check(input.text == "probe_fullscreen ", "selecting a command with arguments adds a space")
	_check(_find_button(box, "true") != null, "selecting a command refreshes suggestions for its arguments")

	input.text = "probe_fullscreen true"
	input.caret_column = 5
	input.text_changed.emit(input.text)
	await get_tree().process_frame
	command_button = _find_button(box, "probe_fullscreen")
	_check(command_button != null, "command is suggested in the middle of input")
	if command_button != null:
		command_button.pressed.emit()
	_check(input.text == "probe_fullscreen true", "command replacement preserves following arguments")

	var choices := GodecoCommand.new(&"probe_choices")
	choices.add_argument(GodecoCommandArgument.new(&"value").set_choices(["No Limit", "High Quality"]))
	choices.add_argument(GodecoCommandArgument.new(&"next").set_optional())
	choices.set_callback(_callback)
	_check(_console.register_command(choices) == OK, "choice command registers")
	input.text = "probe_choices No Limit trailing"
	input.caret_column = input.text.find("Limit") + 2
	input.text_changed.emit(input.text)
	await get_tree().process_frame
	choice = _find_button(box, "No Limit")
	_check(choice != null, "multi-word choice is suggested in the middle of input")
	if choice != null:
		choice.pressed.emit()
	_check(input.text == "probe_choices \"No Limit\" trailing", "multi-word replacement preserves following arguments")

	if _failures.is_empty():
		print("GODECO_CONSOLE_SUGGESTION_SELECTION_PROBE_PASSED")
		get_tree().quit(0)
		return
	for failure: String in _failures:
		push_error("Godeco Commands suggestion selection probe: %s" % failure)
	get_tree().quit(1)


func _provide_choices(_context: GodecoCommandCall) -> PackedStringArray:
	_provider_calls += 1
	return ["No Limit", String.chr(0x00e9) + "clair"]


func _callback(_context: GodecoCommandCall) -> void:
	pass


func _find_button(box: VBoxContainer, value: String) -> Button:
	for child: Node in box.get_children():
		var button: Button = child as Button
		if button != null and button.text == value:
			return button
	return null


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures.append(description)
