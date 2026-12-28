class_name GodecoCommandRegistry
extends RefCounted

## Stores commands, validates registrations, and discovers command scripts.
## Example: `registry.register(command)` makes a command available by name and alias.

## Canonical command names mapped to their definitions.
var _commands: Dictionary[StringName, GodecoCommand] = {}

## Lowercase canonical names and aliases mapped to their command definitions.
var _lookup: Dictionary[StringName, GodecoCommand] = {}

## Command script instances keep their callbacks alive.
var _command_scripts: Array[RefCounted] = []

## Godot's fuzzy matcher used to rank command-name suggestions.
var _fuzzy_search: FuzzySearch = FuzzySearch.new()

var _valid: bool = true
var _context: WeakRef
var _metadata: Dictionary[StringName, Array] = {}
var _keys: Dictionary[StringName, Array] = {}
var _lookup_keys: Dictionary[StringName, StringName] = {}


func _init(context: GodecoCommander = null) -> void:
	if context != null:
		_context = weakref(context)


## Invalidates this registry and releases commands and script instances.
func invalidate() -> void:
	if not _valid:
		return
	for key: StringName in _commands.keys():
		_remove_key(key)
	_command_scripts.clear()
	_valid = false


## Registers a command created in code or by a command script.
## Returns [constant OK] or an [enum Error] describing why registration failed.
func register(command: GodecoCommand) -> Error:
	if not _valid:
		return ERR_INVALID_PARAMETER
	return _register(command)


## Removes a command by canonical name or alias, case-insensitively.
func remove(command_name: StringName) -> Error:
	if not _valid:
		return ERR_INVALID_PARAMETER
	var lookup_key: StringName = StringName(String(command_name).to_lower())
	_prune_lookup(lookup_key)
	if not _lookup_keys.has(lookup_key):
		return ERR_DOES_NOT_EXIST
	_remove_key(_lookup_keys[lookup_key])
	return OK


## Recursively registers command scripts found under [param path].
## Returns [constant ERR_INVALID_PARAMETER] for invalid paths and [constant ERR_DOES_NOT_EXIST]
## when the directory cannot be opened.
func register_from_directory(path: String) -> Error:
	if not _valid:
		return ERR_INVALID_PARAMETER
	_prune()
	var normalized_path: String = path.simplify_path().trim_suffix("/")
	if not normalized_path.begins_with("res://") or normalized_path == "res://":
		return ERR_INVALID_PARAMETER
	return _scan(normalized_path)


## Registers command scripts from each configured directory, ignoring duplicate paths.
## Returns the last non-OK error while continuing to process the remaining directories.
func register_from_directories(paths: Array[String]) -> Error:
	if not _valid:
		return ERR_INVALID_PARAMETER
	_prune()
	var scanned: PackedStringArray = []
	var result: Error = OK
	for path: String in paths:
		var normalized_path: String = path.simplify_path().trim_suffix("/")
		if not normalized_path.begins_with("res://") or normalized_path == "res://":
			push_error("Godeco Commands: invalid command directory: '%s'." % path)
			result = ERR_INVALID_PARAMETER
			continue
		if scanned.has(normalized_path):
			continue
		scanned.append(normalized_path)

		var directory_result: Error = _scan(normalized_path, normalized_path == GodecoCommandsConfig.DEFAULT_DEV_PATH)
		if directory_result != OK:
			result = directory_result
	return result


## Returns the command matching a canonical name or alias, case-insensitively.
## Returns [code]null[/code] when no command matches.
func get_command(command_name: StringName) -> GodecoCommand:
	if not _valid:
		return null
	var key: StringName = StringName(String(command_name).to_lower())
	_prune_lookup(key)
	return _lookup.get(key)


## Returns every registered command sorted by canonical name.
func get_all_commands() -> Array[GodecoCommand]:
	var commands: Array[GodecoCommand] = []
	if not _valid:
		return commands
	_prune()
	for command: GodecoCommand in _commands.values():
		commands.append(command)
	commands.sort_custom(func(a: GodecoCommand, b: GodecoCommand) -> bool:
		return a.name < b.name
	)
	return commands


## Returns fuzzy-matched commands in relevance order. An empty query returns every command.
func get_suggested_commands(query: String) -> Array[GodecoCommand]:
	var commands: Array[GodecoCommand] = get_all_commands()
	if query.is_empty() or commands.is_empty():
		return commands

	var command_names: PackedStringArray = []
	for command: GodecoCommand in commands:
		command_names.append(String(command.name))
	_fuzzy_search.max_results = command_names.size()

	var matches: Array[FuzzySearchMatch] = _fuzzy_search.search_all(query, command_names)
	var suggestions: Array[GodecoCommand] = []
	for search_result: FuzzySearchMatch in matches:
		var command: GodecoCommand = get_command(StringName(search_result.target))
		if command != null:
			suggestions.append(command)
	return suggestions


## Returns matching command names and aliases, ranked by relevance.
func get_suggested_names(query: String) -> PackedStringArray:
	var names: PackedStringArray = []
	for command: GodecoCommand in get_all_commands():
		names.append(String(command.name))
		for alias: StringName in command.aliases:
			names.append(String(alias))
	if query.is_empty():
		names.sort()
		return names
	if names.is_empty():
		return names
	_fuzzy_search.max_results = names.size()
	var results: PackedStringArray = []
	for match_result: FuzzySearchMatch in _fuzzy_search.search_all(query, names):
		results.append(match_result.target)
	return results


## Recursively scans directories and registers valid command scripts.
func _scan(path: String, optional: bool = false) -> Error:
	if not _valid:
		return ERR_INVALID_PARAMETER
	var directory: DirAccess = DirAccess.open(path)
	if directory == null:
		if optional:
			return OK
		push_warning("Godeco Commands: cannot open command directory '%s'." % path)
		return ERR_DOES_NOT_EXIST

	var folders: PackedStringArray = directory.get_directories()
	folders.sort()
	var result: Error = OK
	for folder: String in folders:
		var folder_result: Error = _scan(path.path_join(folder))
		if folder_result != OK:
			result = folder_result

	var files: PackedStringArray = directory.get_files()
	files.sort()
	var seen_scripts: Dictionary[String, bool] = {}
	for file: String in files:
		var script_path: String = _normalize_path(path.path_join(file))
		if not script_path.ends_with(".gd"):
			continue
		if seen_scripts.has(script_path):
			continue
		seen_scripts[script_path] = true

		var script: GDScript = load(script_path) as GDScript
		if script == null:
			push_error("Godeco Commands: failed to load command script '%s'." % script_path)
			result = ERR_CANT_OPEN
			continue
		if not ClassDB.is_parent_class(script.get_instance_base_type(), &"RefCounted"):
			push_error("Godeco Commands: command script must extend RefCounted: %s" % script_path)
			result = ERR_INVALID_DATA
			continue
		if not script.can_instantiate():
			push_error("Godeco Commands: cannot instantiate command script '%s'." % script_path)
			result = ERR_CANT_CREATE
			continue

		var command_script: RefCounted = script.new() as RefCounted
		if command_script == null:
			push_error("Godeco Commands: failed to instantiate command script '%s'." % script_path)
			result = ERR_CANT_CREATE
			continue

		var get_commands: Callable = Callable(command_script, &"get_commands")
		if not get_commands.is_valid() or get_commands.get_argument_count() != 1:
			push_error("Godeco Commands: '%s' must define get_commands(commander)." % script_path)
			result = ERR_INVALID_DATA
			continue
		var context: GodecoCommander = _context.get_ref() as GodecoCommander if _context != null else null
		var provided_commands: Variant = get_commands.call(context)
		if not provided_commands is Array:
			push_error("Godeco Commands: get_commands in '%s' must return an Array of commands." % script_path)
			result = ERR_INVALID_DATA
			continue
		_command_scripts.append(command_script)
		for item: Variant in provided_commands:
			if not item is GodecoCommand:
				push_error("Godeco Commands: get_commands in '%s' returned a non-command value." % script_path)
				result = ERR_INVALID_DATA
				continue
			var command: GodecoCommand = item
			var registration_error: Error = _register(command)
			if registration_error != OK:
				var command_name: String = String(command.name) if command != null else "<null>"
				push_error("Godeco Commands: could not register command '%s' from '%s': %s." % [
					command_name, script_path, error_string(registration_error),
				])
				result = registration_error
	return result


## Normalizes remapped or exported command script paths to their source script paths.
func _normalize_path(path: String) -> String:
	var normalized: String = path.trim_suffix(".remap")
	if normalized.ends_with(".gdc"):
		normalized = normalized.get_basename() + ".gd"
	return normalized


## Validates and stores a command and all of its aliases atomically.
func _register(command: GodecoCommand) -> Error:
	if not _valid:
		return ERR_INVALID_PARAMETER
	if (
		command == null
		or command.name.is_empty()
		or not command.callback.is_valid()
		or command.callback.get_argument_count() != 1
	):
		return ERR_INVALID_PARAMETER

	var name_key: StringName = StringName(String(command.name).to_lower())
	var registration_keys: Array[StringName] = [name_key]
	for alias: StringName in command.aliases:
		if alias.is_empty():
			return ERR_INVALID_PARAMETER
		var alias_key: StringName = StringName(String(alias).to_lower())
		if registration_keys.has(alias_key):
			return ERR_ALREADY_EXISTS
		registration_keys.append(alias_key)

	var argument_names: Array[StringName] = []
	var saw_optional: bool = false
	for index: int in command.arguments.size():
		var argument: GodecoCommandArgument = command.arguments[index]
		if argument == null or argument.name.is_empty() or argument.type == null:
			return ERR_INVALID_PARAMETER
		if argument_names.has(argument.name):
			return ERR_ALREADY_EXISTS
		argument_names.append(argument.name)
		if argument.variadic and index != command.arguments.size() - 1:
			return ERR_INVALID_PARAMETER
		if saw_optional and not argument.optional:
			return ERR_INVALID_PARAMETER
		saw_optional = argument.optional

	for key: StringName in registration_keys:
		_prune_lookup(key)
		if _lookup.has(key):
			return ERR_ALREADY_EXISTS

	_commands[name_key] = command
	_metadata[name_key] = _command_metadata(command)
	_keys[name_key] = registration_keys.duplicate()
	for key: StringName in registration_keys:
		_lookup[key] = command
		_lookup_keys[key] = name_key
	return OK


## A changed definition is removed rather than leaving stale aliases or invalid argument metadata.
func _command_metadata(command: GodecoCommand) -> Array:
	var metadata: Array = [command.name, command.aliases.duplicate(), command.callback]
	for argument: GodecoCommandArgument in command.arguments:
		if argument == null:
			metadata.append(null)
		else:
			metadata.append([
				argument.name, argument.type, argument.optional, argument.variadic,
				argument.default_value, argument.choices.duplicate(),
			])
	return metadata


func _prune() -> void:
	for key: StringName in _commands.keys():
		_prune_key(key)


func _prune_lookup(lookup_key: StringName) -> void:
	if _lookup_keys.has(lookup_key):
		_prune_key(_lookup_keys[lookup_key])


func _prune_key(key: StringName) -> void:
	var command: GodecoCommand = _commands[key]
	if not command.callback.is_valid():
		return
	if _metadata[key] != _command_metadata(command):
		push_warning("Godeco Commands: removing command '%s' because its registered definition changed." % key)
		_remove_key(key)


func _remove_key(key: StringName) -> void:
	for lookup_key: StringName in _keys.get(key, []):
		_lookup.erase(lookup_key)
		_lookup_keys.erase(lookup_key)
	_metadata.erase(key)
	_keys.erase(key)
	_commands.erase(key)
