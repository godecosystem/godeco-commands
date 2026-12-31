extends GodecoCommandProvider

## Built-in help provider for listing commands and describing one command.
## Example: `help` lists the registry; `help <command>` describes the selected command.

## Creates the built-in help command.
func get_commands(_commander: GodecoCommander) -> Array[GodecoCommand]:
	var argument: GodecoCommandArgument = GodecoCommandArgument.new(
		&"command", GodecoCommandStringNameType.new(),
	)\
	.set_description("Command to describe.")\
	.set_suggestion_provider(_suggest_commands)\
	.set_optional()

	var command: GodecoCommand = GodecoCommand.new(&"help")\
	.set_description("Lists every command, or details one of them.")\
	.set_aliases([&"?"])\
	.add_argument(argument)\
	.set_callback(_run_help)

	return [command]


## Suggests command names and aliases from the active commander.
func _suggest_commands(context: GodecoCommandCall) -> PackedStringArray:
	if context.commander == null or context.commander.get_registry() == null:
		push_error("Help suggestions require a valid commander.")
		return []
	return context.commander.get_registry().get_suggested_names("")


## Lists commands or returns details for the requested command.
func _run_help(context: GodecoCommandCall) -> GodecoCommandResult:
	if context.commander == null:
		return GodecoCommandResult.new(
			"Help is not attached to a commander.",
			GodecoCommandResult.Status.ERROR,
		)

	var requested: StringName = context.get_arg(&"command", &"")
	if requested.is_empty():
		return GodecoCommandResult.new(_list_all(context.commander))

	var command: GodecoCommand = context.commander.get_command(requested)
	if command == null:
		return GodecoCommandResult.new(
			"Unknown command: '%s'." % requested,
			GodecoCommandResult.Status.ERROR,
		)
	return GodecoCommandResult.new(_describe(command))


## Formats the registered command names and descriptions as plain text.
func _list_all(commander: GodecoCommander) -> String:
	var rows: PackedStringArray = ["Available commands"]
	for command: GodecoCommand in commander.get_commands():
		var line: String = String(command.name)
		if not command.description.is_empty():
			line += " - " + command.description
		rows.append(line)
	rows.append("Type 'help <command>' for details.")
	return "\n".join(rows)


## Formats one command's usage, aliases, and argument details.
func _describe(command: GodecoCommand) -> String:
	var lines: PackedStringArray = [String(command.name)]

	if not command.description.is_empty():
		lines.append(command.description)

	lines.append("Usage: %s" % command.get_usage())

	if not command.aliases.is_empty():
		var alias_names: PackedStringArray = []
		for alias: StringName in command.aliases:
			alias_names.append(String(alias))
		lines.append("Aliases: %s" % ", ".join(alias_names))

	if command.arguments.is_empty():
		lines.append("Takes no arguments.")
		return "\n".join(lines)

	lines.append("Arguments:")
	for argument: GodecoCommandArgument in command.arguments:
		var line: String = "%s (%s)" % [argument.get_usage_string(), _describe_requirement(argument)]
		if not argument.description.is_empty():
			line += " - " + argument.description
		lines.append(line)
	return "\n".join(lines)


## Describes whether an argument is required or optional.
func _describe_requirement(argument: GodecoCommandArgument) -> String:
	if not argument.optional:
		return "required"

	var label: String = "optional"
	if not argument.default_value.is_empty():
		label += ", default %s" % argument.default_value
	return label
