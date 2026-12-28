class_name GodecoCommandParser
extends RefCounted

## Tokenizes input and binds tokens to the typed positional arguments of a command.
## Example: `parser.bind(command, parser.tokenize("help"), context, config)`.

## Checks complete command input without restricting incomplete input used for suggestions.
func get_syntax_error(line: String) -> String:
	var quote: String = ""
	for character: String in line:
		if not quote.is_empty():
			if character == quote:
				quote = ""
		elif character == "\"" or character == "'":
			quote = character
	return "Unterminated quoted argument." if not quote.is_empty() else ""


## Splits on whitespace while keeping quoted spans together as one token.
func tokenize(line: String) -> PackedStringArray:
	var tokens: PackedStringArray = []
	var current: String = ""
	var quote: String = ""
	var started: bool = false

	for index: int in line.length():
		var character: String = line[index]
		if not quote.is_empty():
			if character == quote:
				quote = ""
			else:
				current += character
		elif character == "\"" or character == "'":
			quote = character
			started = true
		elif character == " " or character == "\t":
			if started:
				tokens.append(current)
				current = ""
				started = false
		else:
			current += character
			started = true

	if started:
		tokens.append(current)
	return tokens


## Returns value suggestions at the caret, using completed arguments as provider context.
## Replaces [param replacement_range] contents with the corresponding input span.
func get_suggestions_at(
	text: String,
	position: int,
	registry: GodecoCommandRegistry,
	config: GodecoCommandsConfig,
	replacement_range: Array[Vector2i] = [],
	invocation_data: Dictionary = {},
	origin_context: GodecoCommander = null,
) -> PackedStringArray:
	if registry == null or config == null or position < 0 or position > text.length():
		push_error("Godeco Commands: suggestion parsing requires a registry, configuration, and valid position.")
		return []
	var prefix: String = text.substr(0, position)
	var tokens: PackedStringArray = tokenize(prefix)
	var quote: String = ""
	for character: String in prefix:
		if not quote.is_empty():
			if character == quote:
				quote = ""
		elif character == "\"" or character == "'":
			quote = character
	var ends_in_separator: bool = (
		quote.is_empty() and not prefix.is_empty()
		and (prefix.ends_with(" ") or prefix.ends_with("\t"))
	)
	var ranges: Array[Vector2i] = _token_ranges(prefix)
	replacement_range.clear()
	replacement_range.append(Vector2i(position, position))
	if tokens.is_empty() or ends_in_separator:
		for token_range: Vector2i in _token_ranges(text):
			if token_range.x == position:
				replacement_range[0] = token_range
				break
	var query: String = ""
	if not ends_in_separator and not tokens.is_empty():
		query = tokens[tokens.size() - 1]
		tokens.remove_at(tokens.size() - 1)
		var start: int = ranges.back().x
		for token_range: Vector2i in _token_ranges(text):
			if token_range.x == start:
				replacement_range[0] = Vector2i(start, token_range.y)
				break
	if tokens.is_empty():
		return registry.get_suggested_names(query)

	var command: GodecoCommand = registry.get_command(StringName(tokens[0]))
	if command == null:
		return []
	tokens.remove_at(0)
	var context: GodecoCommandCall = GodecoCommandCall.new(invocation_data, origin_context)
	var token_index: int = 0
	for argument: GodecoCommandArgument in command.arguments:
		var values: Array = []
		while token_index < tokens.size():
			if not argument.variadic and not query.is_empty():
				var partial: String = " ".join(tokens.slice(token_index)) + " " + query
				for choice: String in argument.choices:
					if choice.to_lower().begins_with(partial.to_lower()):
						replacement_range[0].x = ranges[token_index + 1].x
						return _argument_suggestions(argument, partial, context, config)
			var end_index: int = token_index + 1 if argument.variadic else _choice_end(argument, tokens, token_index)
			var token: String = " ".join(tokens.slice(token_index, end_index))
			var parsed: GodecoCommandTypeResult = argument.parse_token(token, config)
			if not parsed.succeeded:
				# A multi-word choice may still be under construction.
				var partial: String = " ".join(tokens.slice(token_index))
				if not query.is_empty():
					partial += " " + query
				for choice: String in argument.choices:
					if choice.to_lower().begins_with(partial.to_lower()):
						replacement_range[0].x = ranges[token_index + 1].x
						return _argument_suggestions(argument, partial, context, config)
				return []
			values.append(parsed.value)
			token_index = end_index
			if not argument.variadic:
				context.set_arg(argument.name, parsed.value)
				break
		if argument.variadic:
			if not values.is_empty():
				context.set_arg(argument.name, values)
			return _argument_suggestions(argument, query, context, config)
		if values.is_empty():
			return _argument_suggestions(argument, query, context, config)
	return []


func _token_ranges(text: String) -> Array[Vector2i]:
	var ranges: Array[Vector2i] = []
	var start: int = -1
	var quote: String = ""
	for index: int in text.length():
		var character: String = text[index]
		if start == -1:
			if character == " " or character == "\t":
				continue
			start = index
		if not quote.is_empty():
			if character == quote:
				quote = ""
		elif character == "\"" or character == "'":
			quote = character
		elif character == " " or character == "\t":
			ranges.append(Vector2i(start, index))
			start = -1
	if start != -1:
		ranges.append(Vector2i(start, text.length()))
	return ranges


func _argument_suggestions(
	argument: GodecoCommandArgument,
	query: String,
	context: GodecoCommandCall,
	config: GodecoCommandsConfig,
) -> PackedStringArray:
	var boolean_tokens: PackedStringArray = []
	if argument.type is GodecoCommandBoolType and argument.choices.is_empty():
		boolean_tokens.append_array(config.true_tokens)
		boolean_tokens.append_array(config.false_tokens)
	return argument.get_suggestions(query, context, boolean_tokens)


## Uses the longest accepted multi-token choice, matching normal argument binding.
func _choice_end(argument: GodecoCommandArgument, tokens: PackedStringArray, start: int) -> int:
	if not argument.choices.is_empty():
		for end: int in range(tokens.size(), start, -1):
			if argument.choices.has(" ".join(tokens.slice(start, end))):
				return end
	return start + 1


## Parses [param tokens], stores typed values in [param context], and returns an error message.
## Returns an empty string on success.
func bind(
	command: GodecoCommand,
	tokens: PackedStringArray,
	context: GodecoCommandCall,
	config: GodecoCommandsConfig,
) -> String:
	var index: int = 0

	for argument: GodecoCommandArgument in command.arguments:
		if argument.variadic:
			var rest: Array = []
			while index < tokens.size():
				var variadic_result: GodecoCommandTypeResult = argument.parse_token(
					tokens[index], config,
				)
				if not variadic_result.succeeded:
					return _type_error(argument, tokens[index], variadic_result.error_message)
				rest.append(variadic_result.value)
				index += 1
			if rest.is_empty() and not argument.optional:
				return "Missing required argument '%s'." % argument.name
			context.arguments[argument.name] = rest
			if not rest.is_empty():
				context.provided_arguments[argument.name] = true
			continue

		if index >= tokens.size():
			if not argument.optional:
				return "Missing required argument '%s'." % argument.name
			var default_value: GodecoCommandTypeResult = argument.get_default_value(
				config,
			)
			if not default_value.succeeded:
				return "Invalid default for argument '%s': %s" % [
					argument.name, default_value.error_message,
				]
			context.arguments[argument.name] = default_value.value
			continue

		var token: String = tokens[index]
		var consumed_tokens: int = 1
		if not argument.choices.is_empty():
			var end_index: int = _choice_end(argument, tokens, index)
			token = " ".join(tokens.slice(index, end_index))
			consumed_tokens = end_index - index
		var parsed_result: GodecoCommandTypeResult = argument.parse_token(token, config)
		if not parsed_result.succeeded:
			return _type_error(argument, token, parsed_result.error_message)
		context.arguments[argument.name] = parsed_result.value
		context.provided_arguments[argument.name] = true
		index += consumed_tokens

	if index < tokens.size():
		return "Too many arguments: expected at most %d." % command.arguments.size()
	return ""


## Formats a binding error using the argument's choices, converter label, and parse message.
func _type_error(argument: GodecoCommandArgument, token: String, parse_error: String) -> String:
	if not argument.choices.is_empty():
		return "Argument '%s' must be one of: %s." % [argument.name, ", ".join(argument.choices)]
	var message: String = "Argument '%s' expects a %s, got '%s'." % [
		argument.name, argument.get_type_name(), token,
	]
	if not parse_error.is_empty():
		message += " " + parse_error
	return message
