class_name GodecoCommandSuggestionEdit
extends RefCounted

## Text and zero-based character position after applying a suggestion.

var text: String
var position: int


func _init(updated_text: String, updated_position: int) -> void:
	text = updated_text
	position = updated_position
