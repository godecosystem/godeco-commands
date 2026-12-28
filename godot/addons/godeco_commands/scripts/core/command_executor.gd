class_name GodecoCommandExecutor
extends RefCounted

## Parses command-line input, validates its arguments, and dispatches the resolved command.
## Example: `executor.execute("help", registry, config)` returns a [GodecoCommandResult].

## Parser used to tokenize input and bind typed arguments.
static var _parser: GodecoCommandParser = GodecoCommandParser.new()


## Returns the stateless parser shared by execution and suggestions.
static func get_parser() -> GodecoCommandParser:
	return _parser


## Executes [param input] using the supplied command registry and configuration.
func execute(
	input: String,
	registry: GodecoCommandRegistry,
	config: GodecoCommandsConfig,
	invocation_data: Dictionary = {},
	origin_context: GodecoCommander = null,
) -> GodecoCommandResult:
	if registry == null or config == null:
		push_error("Godeco Commands: command execution requires a registry and configuration.")
		return GodecoCommandResult.new(
			"Command execution is not configured.",
			GodecoCommandResult.Status.ERROR,
		)

	var syntax_error: String = _parser.get_syntax_error(input)
	if not syntax_error.is_empty():
		return GodecoCommandResult.new(syntax_error, GodecoCommandResult.Status.ERROR)
	var tokens: PackedStringArray = _parser.tokenize(input)
	if tokens.is_empty():
		return GodecoCommandResult.new()

	var command: GodecoCommand = registry.get_command(StringName(tokens[0]))
	if command == null:
		return GodecoCommandResult.new(
			"Unknown command: '%s'." % tokens[0],
			GodecoCommandResult.Status.ERROR,
		)
	if not command.callback.is_valid():
		return GodecoCommandResult.new(
			"Command '%s' has an invalid callback target. Remove or replace the command." % tokens[0],
			GodecoCommandResult.Status.ERROR,
		)

	tokens.remove_at(0)
	var context: GodecoCommandCall = GodecoCommandCall.new(invocation_data, origin_context)
	var binding_error: String = _parser.bind(command, tokens, context, config)
	if not binding_error.is_empty():
		return GodecoCommandResult.new(
			"%s\nUsage: %s" % [binding_error, command.get_usage()],
			GodecoCommandResult.Status.ERROR,
		)
	return command.execute(context)
