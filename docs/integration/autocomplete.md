---
title: Autocomplete
description: Show fuzzy-matched command suggestions and replace text at the caret in a LineEdit.
---

## Why use a suggestor

Players and testers should not have to memorize every command name or argument choice. `GodecoCommandsSuggestor` reads your commander's registered commands, aliases, choices, and dynamic suggestion providers to return fuzzy-matched hints at the player's caret—and safely replaces just the active word when they pick one.

The built-in `help` command suggests registered command names and aliases as you type its argument, such as `help pa`.

## Show suggestions while typing

Create a `GodecoCommandsSuggestor` for your commander, then call `get_suggestions_at(text, caret_column, max_return)` whenever the text or caret moves.

This script shows a list of clickable suggestion buttons below a `LineEdit` and completes the top match when the player presses `Tab`, following the same pattern as the included console example:

```gdscript title="console_autocomplete.gd"
extends Control

@onready var _input_line: LineEdit = %LineEdit
@onready var _suggestions_box: VBoxContainer = %SuggestionsVBox

var _commander: GodecoCommander
var _suggestor: GodecoCommandsSuggestor
var _last_text: String = ""
var _last_caret: int = -1


func _ready() -> void:
	_commander = GodecoCommander.new()
	_suggestor = GodecoCommandsSuggestor.new(_commander)
	_input_line.text_changed.connect(_on_text_changed)
	_input_line.gui_input.connect(_on_input_gui_input)


func _on_text_changed(_new_text: String) -> void:
	_refresh_suggestions.call_deferred()


func _refresh_suggestions() -> void:
	var text: String = _input_line.text
	var caret: int = _input_line.caret_column
	if text == _last_text and caret == _last_caret:
		return

	_last_text = text
	_last_caret = caret

	if caret <= 0 or text.strip_edges().is_empty():
		_clear_suggestions()
		return

	var suggestions: PackedStringArray = _suggestor.get_suggestions_at(text, caret, 10)
	_rebuild_buttons(suggestions)


func _rebuild_buttons(suggestions: PackedStringArray) -> void:
	_clear_suggestions()
	for suggestion: String in suggestions:
		var button := Button.new()
		button.text = suggestion
		button.pressed.connect(_apply_suggestion.bind(suggestion))
		_suggestions_box.add_child(button)


func _clear_suggestions() -> void:
	for child: Node in _suggestions_box.get_children():
		_suggestions_box.remove_child(child)
		child.queue_free()
```

Use `call_deferred()` after `text_changed` or `gui_input` so Godot finishes updating `caret_column` before you query suggestions.

## Replace text at the caret

When the player clicks a suggestion or presses `Tab`, pass the exact `text`, chosen `suggestion`, and `caret_column` to `apply_suggestion_at()`. It returns a `GodecoCommandSuggestionEdit` containing the updated `text` and new caret `position`:

```gdscript
func _on_input_gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB and _suggestions_box.get_child_count() > 0:
			var first: Button = _suggestions_box.get_child(0) as Button
			if first != null:
				_apply_suggestion(first.text)
				_input_line.accept_event()
				return

	_refresh_suggestions.call_deferred()


func _apply_suggestion(suggestion: String) -> void:
	if _input_line.text != _last_text or _input_line.caret_column != _last_caret:
		_refresh_suggestions.call_deferred()
		return

	var edit: GodecoCommandSuggestionEdit = _suggestor.apply_suggestion_at(
		_input_line.text,
		suggestion,
		_input_line.caret_column,
	)
	if edit == null:
		_clear_suggestions()
		return

	_input_line.text = edit.text
	_input_line.caret_column = edit.position
	_input_line.grab_focus()

	if edit.position > 0 and edit.text.substr(edit.position - 1, 1) == " ":
		_refresh_suggestions()
	else:
		_last_text = _input_line.text
		_last_caret = _input_line.caret_column
		_clear_suggestions()
```

`apply_suggestion_at()` automatically handles two common edge cases:

- **Quotes**: Suggestions containing spaces or quotes are wrapped in `"..."` (or `'...'`) so they parse as a single argument.
- **Trailing space**: Completing a command name that accepts arguments adds a trailing space at the end of the line, so calling `_refresh_suggestions()` immediately shows suggestions for its first argument.

> [!NOTE]
> `apply_suggestion_at()` returns `null` if the text, caret position, `input_prefix`, or commander changed since your last `get_suggestions_at()` call, or if `suggestion` was not in that result.

## Ranges and caller data

`get_suggestions_at()` accepts two optional trailing parameters when your UI needs more control:

```gdscript
var replacement_range: Array[Vector2i] = []
var suggestions: PackedStringArray = _suggestor.get_suggestions_at(
	text,
	caret_column,
	10,
	replacement_range,
	{ "chat_peer": peer_id },
)
```

- `replacement_range` receives a single `Vector2i(start, end)` giving the character span in `text` that `apply_suggestion_at()` will replace—useful for highlighting the active token.
- `data` is forwarded to any dynamic argument function registered with `set_suggestion_provider()` (see [Arguments](../commands/arguments.md)).
