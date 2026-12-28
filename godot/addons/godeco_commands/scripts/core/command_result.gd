class_name GodecoCommandResult
extends RefCounted

## Result of a command callback, containing its success state and user-facing message.
## Example: `return GodecoCommandResult.new("Saved.")`.

## Outcome values that distinguish successful command results from reported errors.
enum Status {
	OK, # The command completed successfully.
	ERROR # The command could not complete as requested.
}

## Rendering format for the result message.
enum Format {
	PLAIN_TEXT,
	BBCODE,
}

## Status returned by the command callback.
var status: Status = Status.OK

## Optional text for the caller to display or otherwise handle.
var message: String = ""

## Message format; plain text is the default.
var format: Format = Format.PLAIN_TEXT

## Optional structured data for clients that do not display the message.
var data: Variant


## Creates a result with a message, status, and optional rendering format.
func _init(
	result_message: String = "",
	result_status: Status = Status.OK,
	result_format: Format = Format.PLAIN_TEXT,
	result_data: Variant = null,
) -> void:
	message = result_message
	status = result_status
	format = result_format
	data = result_data


## Returns whether [member status] is [constant Status.OK].
func is_ok() -> bool:
	return status == Status.OK


## Returns whether [member message] contains any text.
func has_message() -> bool:
	return not message.is_empty()
