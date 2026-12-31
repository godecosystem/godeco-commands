extends PanelContainer

## Minimal console UI that displays submitted commands and BBCode results.
@onready var _output_scroll: ScrollContainer = %ScrollContainer
@onready var _output_lines: VBoxContainer = %OutputLines
@onready var _input_line: LineEdit = %LineEdit
@onready var _clear_button: Button = %ClearButton
@onready var _suggestion_panel: ScrollContainer = %SuggestionsPanel
@onready var _suggestions_box: VBoxContainer = %SuggestionsVBox
@onready var _suggestion_button: Button = %SuggestionButton.duplicate()

@export var context_id: StringName = &"console"
@export var context_config: GodecoCommandsConfig
@export var global_context: bool = true
@export var input_key_name: StringName = &"console"
@export var error_color: Color = Color("#ff8080")

var suggestor: GodecoCommandsSuggestor
var _context: GodecoCommander
var _history: GodecoCommandHistory = GodecoCommandHistory.new()
var _cursor_position: int = -1
var _cursor_text: String = ""
var _follow_output: bool = true


func _ready() -> void:
	hide()

	if not InputMap.has_action(input_key_name):
		push_warning("Godeco Commands demo: input action '%s' is not configured; the console cannot be toggled with it." % input_key_name)

	if global_context:
		_context = GodecoCommander.get_global(context_id)
		if _context == null:
			_context = GodecoCommander.new_global(context_id, context_config)
	else:
		_context = GodecoCommander.new(context_config)

	if _context == null:
		push_error("Godeco Commands demo: failed to create context '%s'." % context_id)
		_input_line.editable = false
		return

	if _context.get_command(&"clear") == null:
		var clear_command := GodecoCommand.new(&"clear").set_callback(_clear_console)
		var error: Error = _context.register_command(clear_command)
		if error != OK:
			push_error("Godeco Commands demo: could not register clear: %s." % error_string(error))

	suggestor = GodecoCommandsSuggestor.new(_context)
	_input_line.text_submitted.connect(_on_text_submitted)
	_input_line.text_changed.connect(_on_text_changed)
	_input_line.gui_input.connect(_on_input_line_gui_input)
	_clear_button.pressed.connect(_on_clear_pressed)
	var output_bar: VScrollBar = _output_scroll.get_v_scroll_bar()
	output_bar.changed.connect(_scroll_to_bottom)
	output_bar.value_changed.connect(_on_output_scroll_value_changed)
	_clear_input()

func _input(event: InputEvent) -> void:
	if InputMap.has_action(input_key_name) and event.is_action_pressed(input_key_name):
		toggle()
		# Keeps the key from also being typed into the input line.
		get_viewport().set_input_as_handled()


## Shows or hides the console.
func toggle() -> void:
	visible = not visible
	if visible:
		# edit() also focuses; grab_focus() alone would not let the player type.
		_input_line.edit.call_deferred()


func _exit_tree() -> void:
	if _context.get_command(&"clear") != null:
		_context.remove_command(&"clear")


func _set_suggestions(suggestions: PackedStringArray) -> void:
	for child: Button in _suggestions_box.get_children():
		_suggestions_box.remove_child(child)
		child.queue_free()

	for suggestion: String in suggestions:
		var button: Button = _suggestion_button.duplicate()
		button.text = suggestion
		button.pressed.connect(_on_suggestion_pressed.bind(suggestion))
		_suggestions_box.add_child(button)

	_suggestion_panel.reset_size.call_deferred()

func _clear_console(_invocation: GodecoCommandCall = null) -> void:
	for child: Control in _output_lines.get_children():
		_output_lines.remove_child(child)
		child.queue_free()

func _update_cursor_position() -> void:
	var caret_column: int = _input_line.caret_column
	var text: String = _input_line.text

	if _cursor_position == caret_column and _cursor_text == text:
		return

	_cursor_position = caret_column
	_cursor_text = text

	_clear_button.visible = not text.is_empty()

	if caret_column <= 0 or text.strip_edges().is_empty():
		_suggestion_panel.hide()
		return

	var suggestions: PackedStringArray = suggestor.get_suggestions_at(text, caret_column, 10)

	if suggestions.is_empty():
		_suggestion_panel.hide()
		return

	_set_suggestions(suggestions)

	var caret_position: Vector2 = get_line_edit_caret_pos()
	_suggestion_panel.position.y = _input_line.size.y
	_suggestion_panel.position.x = caret_position.x

	_suggestion_panel.show()

func _on_text_changed(_text: String) -> void:
	_update_cursor_position.call_deferred()


func _on_input_line_gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_UP or event.keycode == KEY_DOWN:
			_input_line.text = _history.previous(_input_line.text) if event.keycode == KEY_UP else _history.next(_input_line.text)
			_input_line.caret_column = _input_line.text.length()
			_input_line.accept_event()
			_update_cursor_position.call_deferred()
			return
		if event.keycode == KEY_TAB and _suggestion_panel.visible and _suggestions_box.get_child_count() > 0:
			var first: Button = _suggestions_box.get_child(0) as Button
			if first != null:
				_on_suggestion_pressed(first.text)
				_input_line.accept_event()
				return
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
			return
	elif event is InputEventMouse and not event.is_pressed():
		return
	elif event is InputEventKey and not event.is_pressed():
		return

	_update_cursor_position.call_deferred()


func _on_suggestion_pressed(suggestion: String) -> void:
	var text: String = _input_line.text
	if text != _cursor_text or _input_line.caret_column != _cursor_position:
		_suggestion_panel.hide()
		_update_cursor_position.call_deferred()
		return

	var edit: GodecoCommandSuggestionEdit = suggestor.apply_suggestion_at(
		text, suggestion, _input_line.caret_column,
	)
	if edit == null:
		_suggestion_panel.hide()
		return
	_input_line.text = edit.text
	_input_line.caret_column = edit.position
	_input_line.grab_focus()
	_input_line.edit()
	if edit.position > 0 and edit.text.substr(edit.position - 1, 1) == " ":
		_update_cursor_position()
	else:
		_cursor_text = _input_line.text
		_cursor_position = _input_line.caret_column
		_suggestion_panel.hide()


func _on_clear_pressed() -> void:
	_clear_input()
	_input_line.edit.call_deferred()


func _clear_input() -> void:
	_input_line.clear()
	_update_cursor_position()

func _on_text_submitted(text: String) -> void:
	_clear_input()
	if text.strip_edges().is_empty():
		return

	_history.add(text)
	_append_line("$ " + text.replace("[", "[lb]"))
	var result: GodecoCommandResult = _context.execute(text)
	if result == null:
		push_error("Godeco Commands demo: command returned no result.")
		_append_line("Command returned no result.", true)
	elif result.has_message():
		var output: String = result.message
		if result.format == GodecoCommandResult.Format.PLAIN_TEXT:
			output = output.replace("[", "[lb]")
		_append_line(output, not result.is_ok())


func _append_line(bbcode: String, is_error: bool = false) -> void:
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.selection_enabled = true
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if is_error:
		label.add_theme_color_override("default_color", error_color)
	_output_lines.add_child(label)
	label.text = bbcode


func _scroll_to_bottom() -> void:
	var bar: VScrollBar = _output_scroll.get_v_scroll_bar()
	if _follow_output:
		bar.value = bar.max_value
	elif is_equal_approx(bar.value, maxf(bar.min_value, bar.max_value - bar.page)):
		_follow_output = true


func _on_output_scroll_value_changed(value: float) -> void:
	var bar: VScrollBar = _output_scroll.get_v_scroll_bar()
	_follow_output = is_equal_approx(value, maxf(bar.min_value, bar.max_value - bar.page))

func get_line_edit_caret_pos() -> Vector2:
	var font: Font = _input_line.get_theme_font("font")
	var font_size: int = _input_line.get_theme_font_size("font_size")
	var stylebox: StyleBox = _input_line.get_theme_stylebox("normal")

	# Get the text up to the current caret column
	var text_before_caret: String = _input_line.text.substr(0, _input_line.caret_column)
	var text_width: float = font.get_string_size(text_before_caret, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

	# Account for left padding/margins
	var left_margin: float = stylebox.get_margin(SIDE_LEFT)
	var x_pos: float = left_margin + text_width + _input_line.get_scroll_offset()

	return Vector2(clampf(x_pos, 0.0, _input_line.size.x), 0.0)
