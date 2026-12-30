class_name GodecoCommander
extends RefCounted

## Owns an isolated set of commands and its configuration.
static var _global_contexts: Dictionary[StringName, GodecoCommander] = {}
## Shared, stateless executor for all commanders.
static var _executor: GodecoCommandExecutor = GodecoCommandExecutor.new()

## Registry and configuration belonging to this commander.
var _registry: GodecoCommandRegistry
var _config: GodecoCommandsConfig
## Whether this commander remains available for use.
var _valid: bool = true
var _global_id: StringName


## Creates a named global commander. IDs must be nonempty and unique.
static func new_global(id: StringName, config: GodecoCommandsConfig = null) -> GodecoCommander:
	if String(id).strip_edges().is_empty() or _global_contexts.has(id):
		push_error("Godeco Commands: context id is empty or already registered: '%s'." % id)
		return null
	var context: GodecoCommander = GodecoCommander.new(config, true)
	context._global_id = id
	_global_contexts[id] = context
	context._load_configured_commands()
	return context


## Returns a global commander, or null if no commander has this ID.
static func get_global(id: StringName) -> GodecoCommander:
	return _global_contexts.get(id)


## Removes a global commander and invalidates its existing handles.
static func remove_global(id: StringName) -> Error:
	var context: GodecoCommander = _global_contexts.get(id)
	if context == null:
		push_error("Godeco Commands: context id does not exist: '%s'." % id)
		return ERR_DOES_NOT_EXIST
	context.invalidate()
	return OK


func _init(config: GodecoCommandsConfig = null, _defer_discovery: bool = false) -> void:
	_config = config if config != null else GodecoCommandsConfig.new()
	_registry = GodecoCommandRegistry.new(self)
	if not _defer_discovery:
		_load_configured_commands()


func _load_configured_commands() -> void:
	var error: Error = _registry.register_from_directories(_config.command_paths)
	if error != OK:
		push_warning("Godeco Commands: failed to load configured command scripts: %s." % error_string(error))


## Clears registrations and invalidates this commander and its registry.
func invalidate() -> void:
	if not _valid:
		return
	_valid = false
	if not _global_id.is_empty() and _global_contexts.get(_global_id) == self:
		_global_contexts.erase(_global_id)
	_registry.invalidate()


## Registers a command. Definition changes remove it on the next registry operation.
func register_command(command: GodecoCommand) -> Error:
	if not _valid:
		return ERR_INVALID_PARAMETER
	return _registry.register(command)


## Recursively loads command scripts from a directory.
func register_from_directory(path: String) -> Error:
	if not _valid:
		return ERR_INVALID_PARAMETER
	return _registry.register_from_directory(path)


## Removes a command by name or alias.
func remove_command(command_name: StringName) -> Error:
	if not _valid:
		return ERR_INVALID_PARAMETER
	return _registry.remove(command_name)


## Returns a command by name or alias, or null if it is not registered.
func get_command(command_name: StringName) -> GodecoCommand:
	return _registry.get_command(command_name) if _valid else null


## Returns the registered commands.
func get_commands() -> Array[GodecoCommand]:
	if not _valid:
		var empty: Array[GodecoCommand] = []
		return empty
	return _registry.get_all_commands()


## Returns the underlying registry, or null after invalidation.
func get_registry() -> GodecoCommandRegistry:
	return _registry if _valid else null


## Returns this commander's configuration, or null after invalidation.
func get_config() -> GodecoCommandsConfig:
	return _config if _valid else null


## Returns whether input belongs to this commander, based on its configured prefix.
func is_command(input: String) -> bool:
	if not _valid:
		push_error("Godeco Commands: commander is invalid.")
		return false
	var prefix: String = _config.input_prefix
	if not prefix.is_empty():
		return input.begins_with(prefix)
	return not input.strip_edges().is_empty()


## Parses and runs input, using data supplied by the caller.
func execute(input: String, data: Dictionary = {}) -> GodecoCommandResult:
	if not _valid:
		return _error("Commander is invalid.")
	if not is_command(input):
		return _error("Input is not a command.")
	input = input.substr(_config.input_prefix.length())
	if input.strip_edges().is_empty():
		return _error("Command is empty.")
	return _executor.execute(input, _registry, _config, data, self)


func _error(message: String) -> GodecoCommandResult:
	return GodecoCommandResult.new(message, GodecoCommandResult.Status.ERROR)
