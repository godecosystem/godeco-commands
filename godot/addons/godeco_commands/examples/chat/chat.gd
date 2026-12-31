extends PanelContainer

## Chat box where text starting with the config's input prefix runs a command.
## Use [member commander] to register commands, and [signal message_sent] to send everything else.

signal message_sent(text: String)

const MAX_SUGGESTIONS: int = 4

@export var config: GodecoCommandsConfig = preload("chat_config.tres")
@export var player_name: String = "You"
@export var error_color: Color = Color(0.9, 0.28, 0.3)

var commander: GodecoCommander

var _suggestor: GodecoCommandsSuggestor
var _history: GodecoCommandHistory = GodecoCommandHistory.new()
var _suggestion_caret: int = 0

@onready var _scroll: ScrollContainer = %ScrollContainer
@onready var _messages: VBoxContainer = %Messages
@onready var _suggestions: HBoxContainer = %Suggestions
@onready var _input_line: LineEdit = %LineEdit
@onready var _send_button: Button = %SendButton


func _ready() -> void:
	commander = GodecoCommander.new(config)
	_suggestor = GodecoCommandsSuggestor.new(commander)

	var clear_command := GodecoCommand.new(&"clear")\
		.set_description("Clears the chat.")\
		.set_callback(_run_clear)
	var error: Error = commander.register_command(clear_command)
	if error != OK:
		push_error("Godeco Commands chat: could not register clear: %s." % error_string(error))

	_input_line.text_submitted.connect(submit)
	_input_line.text_changed.connect(_on_text_changed)
	_input_line.gui_input.connect(_on_input_line_gui_input)
	_send_button.pressed.connect(_on_send_pressed)
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	bar.changed.connect(func() -> void: bar.value = bar.max_value)


## Runs [param text] as a command, or sends it as a chat message.
func submit(text: String) -> void:
	_input_line.clear()
	_suggestions.hide()
	if text.strip_edges().is_empty():
		return
	_history.add(text)

	if not commander.is_command(text):
		add_message("%s: %s" % [player_name, text])
		message_sent.emit(text)
		return

	var result: GodecoCommandResult = commander.execute(text)
	if result.has_message():
		var label: RichTextLabel = add_message(
			result.message, result.format == GodecoCommandResult.Format.BBCODE,
		)
		if not result.is_ok():
			label.add_theme_color_override("default_color", error_color)


## Adds a line to the chat. Leave [param bbcode] off for text typed by players.
func add_message(text: String, bbcode: bool = false) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = bbcode
	label.fit_content = true
	label.scroll_active = false
	label.selection_enabled = true
	label.text = text
	_messages.add_child(label)
	return label


func _run_clear(_call: GodecoCommandCall) -> void:
	for child: Node in _messages.get_children():
		child.queue_free()


func _on_text_changed(_text: String) -> void:
	_update_suggestions.call_deferred()


func _update_suggestions() -> void:
	for child: Node in _suggestions.get_children():
		_suggestions.remove_child(child)
		child.queue_free()

	_suggestion_caret = _input_line.caret_column
	var values: PackedStringArray = []
	if not _input_line.text.is_empty():
		values = _suggestor.get_suggestions_at(_input_line.text, _suggestion_caret, MAX_SUGGESTIONS)

	for value: String in values:
		var button := Button.new()
		button.text = value
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_apply_suggestion.bind(value))
		_suggestions.add_child(button)
	_suggestions.visible = not values.is_empty()


func _apply_suggestion(value: String) -> void:
	# Suggestions go stale when the caret moves without the text changing.
	if _input_line.caret_column != _suggestion_caret:
		_update_suggestions()
		return
	var edit: GodecoCommandSuggestionEdit = _suggestor.apply_suggestion_at(
		_input_line.text, value, _suggestion_caret,
	)
	if edit == null:
		return
	_input_line.text = edit.text
	_input_line.caret_column = edit.position
	_suggestions.hide()
	_input_line.edit.call_deferred()


func _on_send_pressed() -> void:
	submit(_input_line.text)
	_input_line.edit.call_deferred()


func _on_input_line_gui_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode == KEY_UP or key.keycode == KEY_DOWN:
		_input_line.text = (
			_history.previous(_input_line.text) if key.keycode == KEY_UP
			else _history.next(_input_line.text)
		)
		_input_line.caret_column = _input_line.text.length()
		_suggestions.hide()
		_input_line.accept_event()
	elif key.keycode == KEY_TAB and _suggestions.visible:
		_apply_suggestion((_suggestions.get_child(0) as Button).text)
		_input_line.accept_event()
