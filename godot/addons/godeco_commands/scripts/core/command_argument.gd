class_name GodecoCommandArgument
extends RefCounted

## Definition of one positional argument, including token parsing and suggestions.
## Example: `GodecoCommandArgument.new(&"target", GodecoCommandStringType.new()).set_optional()`.

## Argument name used by command contexts.
var name: StringName

## Converter that parses this argument's input tokens.
var type: GodecoCommandType

## Fuzzy matcher used to rank this argument's completion candidates.
var _fuzzy_search: FuzzySearch = FuzzySearch.new()

## Help text describing the argument.
var description: String

## Whether the argument may be omitted.
var optional: bool = false

## Parsed with [member type] when the argument is optional and omitted.
var default_value: String = ""

## Restricts accepted tokens and drives console autocomplete.
var choices: PackedStringArray = []

## Autocomplete hints that, unlike [member choices], do not restrict what is accepted.
var suggestions: PackedStringArray = []

## Called during completion for non-restricting dynamic suggestions.
## Signature: [code]func(context: GodecoCommandCall) -> PackedStringArray[/code].
var suggestion_provider: Callable

## Collects every remaining token into an Array. Only meaningful on the last argument.
var variadic: bool = false


## Creates an argument definition, defaulting to raw string input when no type is supplied.
func _init(argument_name: StringName, argument_type: GodecoCommandType = null) -> void:
	name = argument_name
	type = argument_type if argument_type != null else GodecoCommandStringType.new()


## Sets the help text displayed for this argument.
func set_description(value: String) -> GodecoCommandArgument:
	description = value
	return self


## Marks the argument optional and sets its fallback value.
## An empty fallback uses the default value for [member type].
func set_optional(enabled: bool = true, fallback: String = "") -> GodecoCommandArgument:
	optional = enabled
	default_value = fallback
	return self


## Collects all remaining input tokens into an array; use only for the final argument.
func set_variadic(enabled: bool = true) -> GodecoCommandArgument:
	variadic = enabled
	return self


## Restricts accepted input to these values and also exposes them as autocomplete choices.
func set_choices(values: PackedStringArray) -> GodecoCommandArgument:
	choices = values
	return self


## Adds non-restricting autocomplete hints; other input values remain valid.
func set_suggestions(values: PackedStringArray) -> GodecoCommandArgument:
	suggestions = values
	return self


## Sets a callback that returns non-restricting autocomplete hints for the current command context.
func set_suggestion_provider(provider: Callable) -> GodecoCommandArgument:
	suggestion_provider = provider
	return self


## Returns whether this argument has any static or dynamic completion candidates.
func has_suggestions() -> bool:
	return not choices.is_empty() or not suggestions.is_empty() or suggestion_provider.is_valid()


## Returns fuzzy-matched choices, hints, extra candidates, and dynamic provider results.
func get_suggestions(
	query: String,
	context: GodecoCommandCall = null,
	extra_candidates: PackedStringArray = [],
) -> PackedStringArray:
	var candidates: PackedStringArray = choices.duplicate()
	candidates.append_array(suggestions)
	candidates.append_array(extra_candidates)
	if suggestion_provider.is_valid():
		if context == null:
			push_error("GodecoCommandArgument: a command context is required for dynamic suggestions.")
		else:
			var provided: Variant = suggestion_provider.call(context)
			if provided is PackedStringArray:
				var dynamic_suggestions: PackedStringArray = PackedStringArray(provided)
				candidates.append_array(dynamic_suggestions)
			else:
				push_error("GodecoCommandArgument: suggestion provider must return PackedStringArray.")
	var unique: PackedStringArray = []
	for candidate: String in candidates:
		if not unique.has(candidate):
			unique.append(candidate)
	candidates = unique
	if candidates.is_empty():
		return []
	if query.is_empty():
		candidates.sort()
		return candidates

	_fuzzy_search.max_results = candidates.size()
	var matches: Array[FuzzySearchMatch] = _fuzzy_search.search_all(query, candidates)
	var matched_suggestions: PackedStringArray = []
	for search_result: FuzzySearchMatch in matches:
		matched_suggestions.append(search_result.target)
	return matched_suggestions


## Parses [param token] with this argument's converter after applying any choice restriction.
func parse_token(
	token: String,
	config: GodecoCommandsConfig,
) -> GodecoCommandTypeResult:
	if type == null:
		return GodecoCommandTypeResult.new(false, null, "No argument type converter is configured.")
	if not choices.is_empty() and not choices.has(token):
		return GodecoCommandTypeResult.new(
			false,
			null,
			"Must be one of: %s." % ", ".join(choices),
		)
	return type.parse_token(token, config)


## Returns the converter's default value or parses the configured fallback token.
func get_default_value(
	config: GodecoCommandsConfig,
) -> GodecoCommandTypeResult:
	if type == null:
		return GodecoCommandTypeResult.new(false, null, "No argument type converter is configured.")
	if default_value.is_empty():
		var value: Variant = type.get_default_value()
		if not choices.is_empty():
			for choice: String in choices:
				var parsed: GodecoCommandTypeResult = type.parse_token(choice, config)
				if parsed.succeeded and parsed.value == value:
					return GodecoCommandTypeResult.new(true, value)
			return GodecoCommandTypeResult.new(
				false, null, "The type default is not an allowed choice; specify a fallback.",
			)
		return GodecoCommandTypeResult.new(true, value)
	return parse_token(default_value, config)


## Returns the short type label used in command usage and validation errors.
func get_type_name() -> String:
	return type.get_type_name() if type != null else "value"


## Returns this argument's required, optional, or variadic usage notation.
func get_usage_string() -> String:
	var body: String = "%s: %s" % [name, get_type_name()]
	if variadic:
		body += "..."
	return "[%s]" % body if optional else "<%s>" % body
