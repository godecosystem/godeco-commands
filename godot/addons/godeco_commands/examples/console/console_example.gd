extends Control

## Opens the console from a button or the ` key.

const ACTION: StringName = &"console"

@onready var _button: Button = $Button
@onready var _console: PanelContainer = $Console


# Runs before the console's _ready(), which warns when the action is missing.
func _enter_tree() -> void:
	if InputMap.has_action(ACTION):
		return
	InputMap.add_action(ACTION)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_QUOTELEFT
	InputMap.action_add_event(ACTION, key)


func _ready() -> void:
	_button.pressed.connect(_console.toggle)
