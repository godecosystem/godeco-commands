class_name GodecoCommandHistory
extends RefCounted

## In-memory command history for one console input.
## Create an instance per input, add submitted commands, and use previous/next for navigation.

var _max_entries: int = 0
var _allow_duplicates: bool = false
var _entries: PackedStringArray = []
var _position: int = -1
var _draft: String = ""


## Creates a history with a nonnegative limit. Zero disables storage.
## Repeated commands replace their older entry unless allow_duplicates is true.
func _init(max_entries: int = 100, allow_duplicates: bool = false) -> void:
	if max_entries < 0:
		push_error("Godeco Commands: history limit cannot be negative.")
		return
	_max_entries = max_entries
	_allow_duplicates = allow_duplicates


## Records a nonblank command and returns navigation to the current input.
## Commands are stored exactly as supplied.
func add(text: String) -> void:
	if text.strip_edges().is_empty():
		return
	_position = -1
	_draft = ""
	if _max_entries == 0:
		return
	if not _allow_duplicates:
		var existing_index: int = _entries.find(text)
		if existing_index != -1:
			_entries.remove_at(existing_index)
	_entries.append(text)
	if _entries.size() > _max_entries:
		_entries.remove_at(0)


## Returns the preceding command, capturing the current input as a draft on first navigation.
func previous(current_text: String) -> String:
	if _entries.is_empty():
		return current_text
	if _position == -1:
		_draft = current_text
		_position = _entries.size() - 1
	elif _position > 0:
		_position -= 1
	return _entries[_position]


## Returns the next command, restoring the captured draft after the newest entry.
func next(current_text: String) -> String:
	if _position == -1:
		return current_text
	if _position < _entries.size() - 1:
		_position += 1
		return _entries[_position]
	_position = -1
	var draft: String = _draft
	_draft = ""
	return draft


## Removes all commands and resets navigation.
func clear() -> void:
	_entries.clear()
	_position = -1
	_draft = ""
