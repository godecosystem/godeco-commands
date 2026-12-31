extends Control

## Adds a custom command to the chat box.

const Chat := preload("chat.gd")

@onready var _chat: Chat = $Chat


func _ready() -> void:
	var sides := GodecoCommandArgument.new(&"sides", GodecoCommandIntType.new())\
		.set_description("Number of sides on the die.")\
		.set_optional(true, "6")
	var roll := GodecoCommand.new(&"roll")\
		.set_description("Rolls a die.")\
		.add_argument(sides)\
		.set_callback(_roll)
	var error: Error = _chat.commander.register_command(roll)
	if error != OK:
		push_error("Chat example: could not register roll: %s." % error_string(error))

	_chat.add_message("Type a message, or /help to list commands.")


func _roll(call: GodecoCommandCall) -> GodecoCommandResult:
	var sides: int = int(call.get_arg(&"sides", 6))
	if sides < 2:
		return GodecoCommandResult.new("A die needs at least 2 sides.", GodecoCommandResult.Status.ERROR)
	return GodecoCommandResult.new("You rolled %d (1-%d)." % [randi_range(1, sides), sides])
