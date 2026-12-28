class_name GodecoCommandsSuggestor
extends RefCounted

## Suggests commands and argument values for a console without executing them.

var _context: GodecoCommander
var _parser: GodecoCommandParser = GodecoCommandExecutor.get_parser()
var _suggestion_text: String = ""
var _suggestion_position: int = -1
var _suggestion_range: Vector2i = Vector2i(-1, -1)
var _suggestion_prefix: String = ""
var _suggestions: PackedStringArray = []


## Uses [param context] for command lookup, suggestions, and configuration.
func _init(context: GodecoCommander) -> void:
	_context = context


## Returns fuzzy-matched commands in relevance order.
func get_suggested_commands(query: String) -> Array[GodecoCommand]:
	if _context == null or _context.get_registry() == null:
		push_error("Godeco Commands: cannot suggest without a command context and registry.")
		return []
	return _context.get_registry().get_suggested_commands(query)


## Returns candidate values at the caret. A limit of -1 returns all matches.
## Requires the configured input prefix and reports ranges in the original text.
## When matches exist, [param replacement_range] receives their shared input span.
## Caches the returned candidates for [method apply_suggestion_at].
func get_suggestions_at(
	text: String,
	position: int,
	max_return: int = -1,
	replacement_range: Array[Vector2i] = [],
	data: Dictionary = {},
) -> PackedStringArray:
	replacement_range.clear()
	_suggestion_position = -1
	_suggestion_range = Vector2i(-1, -1)
	_suggestions.clear()
	if position < 0 or position > text.length() or max_return < -1:
		push_error("Godeco Commands: invalid suggestion position or limit.")
		return []
	if _context == null or _context.get_registry() == null:
		push_error("Godeco Commands: cannot suggest without a command context and registry.")
		return []
	var config: GodecoCommandsConfig = _context.get_config()
	if config == null:
		push_error("Godeco Commands: cannot suggest without a loaded configuration.")
		return []
	if max_return == 0:
		return []
	var prefix: String = config.input_prefix
	if not prefix.is_empty() and (not text.begins_with(prefix) or position < prefix.length()):
		return []
	var suggestions: PackedStringArray = _parser.get_suggestions_at(
		text.substr(prefix.length()), position - prefix.length(),
		_context.get_registry(), config, replacement_range, data, _context,
	)
	if suggestions.is_empty():
		replacement_range.clear()
		return suggestions
	if max_return > 0 and suggestions.size() > max_return:
		suggestions = suggestions.slice(0, max_return)
	replacement_range[0] += Vector2i(prefix.length(), prefix.length())
	_suggestion_text = text
	_suggestion_position = position
	_suggestion_range = replacement_range[0]
	_suggestion_prefix = prefix
	_suggestions = suggestions.duplicate()
	return suggestions


## Applies a candidate from the latest query without recomputing suggestions.
## Returns [code]null[/code] and reports an error for stale input or an unsupported suggestion.
func apply_suggestion_at(
	text: String,
	suggestion: String,
	position: int,
) -> GodecoCommandSuggestionEdit:
	if position != _suggestion_position or text != _suggestion_text:
		push_error("Godeco Commands: suggestion input has changed; request suggestions again.")
		return null
	if _context == null or _context.get_config() == null \
			or _context.get_config().input_prefix != _suggestion_prefix:
		push_error("Godeco Commands: suggestion context has changed; request suggestions again.")
		return null
	if not _suggestions.has(suggestion):
		push_error("Godeco Commands: suggestion was not returned by the latest query.")
		return null

	var replacement: String = suggestion
	if suggestion.contains(" ") or suggestion.contains("\t") \
			or suggestion.contains("\"") or suggestion.contains("'"):
		if not suggestion.contains("\""):
			replacement = "\"%s\"" % suggestion
		elif not suggestion.contains("'"):
			replacement = "'%s'" % suggestion
		else:
			push_error("Godeco Commands: cannot insert a suggestion containing both quote characters.")
			return null

	var before_suggestion: String = text.substr(
		_suggestion_prefix.length(), _suggestion_range.x - _suggestion_prefix.length(),
	)
	if before_suggestion.strip_edges().is_empty() and _suggestion_range.y == text.length():
		var command: GodecoCommand = _context.get_command(StringName(suggestion))
		if command != null and not command.arguments.is_empty():
			replacement += " "
	return GodecoCommandSuggestionEdit.new(
		text.substr(0, _suggestion_range.x) + replacement + text.substr(_suggestion_range.y),
		_suggestion_range.x + replacement.length(),
	)


## Returns the input span to replace, or (-1, -1) if no suggestions are available.
func get_suggestion_range_at(text: String, position: int) -> Vector2i:
	var replacement_range: Array[Vector2i] = []
	var suggestions: PackedStringArray = get_suggestions_at(text, position, -1, replacement_range)
	if suggestions.is_empty():
		return Vector2i(-1, -1)
	return replacement_range[0]
