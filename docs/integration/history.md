---
title: Command History
description: Let players cycle through previous commands with Up and Down in a LineEdit.
---

## Why use command history

When testing a game or chatting, typing the same command over and over gets frustrating fast. `GodecoCommandHistory` stores submitted lines in memory and tracks the player's position as they press `Up` and `Down`—without tying the logic to any specific UI scene.

## Connect Up and Down to a LineEdit

Create one `GodecoCommandHistory` per input box. Record each submitted line with `add()`, and handle `KEY_UP` and `KEY_DOWN` inside the `LineEdit`'s `gui_input` signal—just like the included console example:

```gdscript title="console_history.gd"
extends Control

@onready var _input_line: LineEdit = %LineEdit

var _commander: GodecoCommander
var _history := GodecoCommandHistory.new()


func _ready() -> void:
	_commander = GodecoCommander.new()
	_input_line.text_submitted.connect(_on_text_submitted)
	_input_line.gui_input.connect(_on_input_gui_input)


func _on_text_submitted(text: String) -> void:
	_input_line.clear()
	if text.strip_edges().is_empty():
		return

	_history.add(text)
	var result: GodecoCommandResult = _commander.execute(text)
	if not result.is_ok():
		push_error(result.message)
	elif result.has_message():
		print(result.message)


func _on_input_gui_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	if event.keycode == KEY_UP:
		_input_line.text = _history.previous(_input_line.text)
		_input_line.caret_column = _input_line.text.length()
		_input_line.accept_event()
	elif event.keycode == KEY_DOWN:
		_input_line.text = _history.next(_input_line.text)
		_input_line.caret_column = _input_line.text.length()
		_input_line.accept_event()
```

Calling `_input_line.accept_event()` stops Godot from using `Up` or `Down` to move UI focus away from the `LineEdit`, and setting `caret_column` to the text length puts the cursor at the end of the recalled command.

## How drafts work

If the player starts typing a new command (for example, `tp 10`) and then presses `Up` to check an earlier command, `previous()` automatically saves `tp 10` as a draft.

- Pressing `Up` repeatedly walks backward to the oldest stored command.
- Pressing `Down` walks forward again, and pressing `Down` past the newest entry restores the saved draft (`tp 10`).
- Calling `add()` resets navigation back to the live input and clears the draft.

## Limits, duplicates, and clearing

Pass optional arguments to `GodecoCommandHistory.new(max_entries, allow_duplicates)` to control how entries are stored:

| Option | Default | What it controls |
| --- | --- | --- |
| `max_entries` | `100` | Maximum number of commands kept in memory; `0` disables storage |
| `allow_duplicates` | `false` | When `false`, repeating a command moves it to the newest spot; set to `true` to keep duplicates |

```gdscript
var history := GodecoCommandHistory.new(50, true)
history.clear()
```

- Blank or whitespace-only strings passed to `add()` are ignored.
- Passing a negative `max_entries` logs an error and leaves storage disabled.
- Call `clear()` to wipe all stored commands and reset the navigation position.
