extends SceneTree

const FIXTURE: String = "res://addons/godeco_commands/tests/multi_context_fixture"
const RESOURCE_CONFIG: GodecoCommandsConfig = preload("res://addons/godeco_commands/tests/multi_context_config.tres")

var failures: PackedStringArray = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var provider_script: GDScript = load("res://addons/godeco_commands/scripts/core/command_provider.gd") as GDScript
	check(provider_script != null and not provider_script.can_instantiate(), "provider base class is abstract")
	check(GodecoCommandResult.new().format == GodecoCommandResult.Format.PLAIN_TEXT, "plain result format")
	check(
		GodecoCommandResult.new("[b]ok[/b]", GodecoCommandResult.Status.OK, GodecoCommandResult.Format.BBCODE).format
		== GodecoCommandResult.Format.BBCODE,
		"explicit result format",
	)
	var config: GodecoCommandsConfig = GodecoCommandsConfig.new()
	config.input_prefix = "/"
	config.command_paths = []
	var first: GodecoCommander = GodecoCommander.new(config)
	var second: GodecoCommander = GodecoCommander.new(config)
	var standalone_config: GodecoCommandsConfig = GodecoCommandsConfig.new()
	standalone_config.command_paths = [FIXTURE]
	check(GodecoCommander.new(standalone_config).get_command(&"discovered") != null, "standalone configured discovery")
	var command: GodecoCommand = GodecoCommand.new(&"echo").set_aliases([&"say"]).set_callback(_echo)
	command.add_argument(GodecoCommandArgument.new(&"text"))
	check(first.register_command(command) == OK, "register")
	check(first.register_command(command) == ERR_ALREADY_EXISTS, "duplicate")
	check(second.get_command(&"echo") == null, "isolation")
	check(first.execute("/SAY hello", {"source": "test"}).message == "test:hello", "invocation and alias")
	check(not first.is_command(" /echo hello"), "exact prefix position")
	check(not first.is_command("echo hello"), "prefix absent")
	check(first.is_command("/") and not first.execute("/").is_ok(), "prefix-only error")
	check(not first.execute("echo hello").is_ok(), "unhandled execute error")
	check(not second.is_command("   "), "blank no-prefix input")
	check(first.remove_command(&"say") == OK and first.get_command(&"echo") == null, "alias removal")
	check(first.remove_command(&"echo") == ERR_DOES_NOT_EXIST, "missing removal")
	check(first.register_command(command) == OK, "reregister")
	command.aliases.append(&"new")
	check(first.get_command(&"say") == null and first.get_command(&"new") == null, "mutation invalidates registration")
	check(first.register_command(command) == OK, "register changed definition")
	command.arguments[0].optional = true
	check(first.get_commands().is_empty(), "argument mutation invalidates registration")

	var target: Node = Node.new()
	check(first.register_command(GodecoCommand.new(&"dead").set_callback(target.set_name)) == OK, "callback registration")
	target.free()
	check(first.execute("/dead").message.contains("invalid callback"), "dead callback reports its cause")
	check(first.remove_command(&"dead") == OK, "dead callback can be removed")

	check(first.register_command(GodecoCommand.new(&"anchor").set_callback(_echo)) == OK, "anchor registration")
	check(
		first.register_from_directory("res://addons/godeco_commands/tests/invalid_command_scripts/signature") == ERR_INVALID_DATA,
		"scripts without the provider base class are rejected",
	)
	check(
		first.register_from_directory("res://addons/godeco_commands/tests/invalid_command_scripts/result") == ERR_INVALID_DATA,
		"null commands from providers are reported",
	)
	check(
		first.register_from_directory("res://addons/godeco_commands/tests/abstract_provider") == ERR_CANT_CREATE,
		"abstract providers cannot be instantiated",
	)
	check(
		first.register_from_directory("res://addons/godeco_commands/tests/inherited_provider") == OK
		and first.execute("/dev_command").message == "dev",
		"providers can inherit from another provider",
	)
	check(first.register_from_directory(FIXTURE) == OK, "context discovery")
	check(first.execute("/discovered").message == "discovered", "context-aware provider")
	var registry: GodecoCommandRegistry = first.get_registry()
	first.invalidate()
	check(first.get_registry() == null and first.get_config() == null and first.get_commands().is_empty(), "invalid getters")
	check(first.register_command(command) == ERR_INVALID_PARAMETER, "invalid registration")
	check(first.remove_command(&"anchor") == ERR_INVALID_PARAMETER, "invalid removal")
	check(first.register_from_directory(FIXTURE) == ERR_INVALID_PARAMETER, "invalid discovery")
	check(not first.execute("/discovered").is_ok(), "invalid execution")
	check(registry.get_command(&"anchor") == null and registry.register(command) == ERR_INVALID_PARAMETER, "invalid registry handle")

	check(GodecoCommander.get_global(&"default") == null, "no context is precreated")
	var default_context: GodecoCommander = GodecoCommander.new_global(&"default")
	check(default_context.get_config() != null and default_context.get_config().input_prefix.is_empty(), "omitted config uses defaults")
	check(default_context.get_command(&"help") != null, "omitted config discovers bundled providers")
	check(GodecoCommander.new_global(&"default") == null, "duplicate global id is rejected")
	check(GodecoCommander.new_global(&"") == null, "empty global id is rejected")
	check(GodecoCommander.new_global(&"  ") == null, "blank global id is rejected")
	var resource_config: GodecoCommandsConfig = RESOURCE_CONFIG
	resource_config.input_prefix = "/"
	var managed: GodecoCommander = GodecoCommander.new_global(&"custom", resource_config)
	check(managed.get_config() == resource_config and managed.get_config().input_prefix == "/", "provided resource config is used")
	check(managed.get_command(&"discovered") != null, "configured manager context discovers providers")
	check(managed.get_command(&"global_visible") != null, "global context is visible during provider discovery")
	check(GodecoCommander.get_global(&"custom") == managed, "global lookup")
	check(managed.execute("/discovered").is_ok() and not managed.is_command("discovered"), "managed prefix and discovered command")
	check(GodecoCommander.remove_global(&"custom") == OK, "global removal")
	check(managed.get_config() == null and GodecoCommander.get_global(&"custom") == null, "removed context invalid")
	check(GodecoCommander.remove_global(&"custom") == ERR_DOES_NOT_EXIST, "missing global removal")
	default_context.invalidate()
	check(GodecoCommander.get_global(&"default") == null, "invalidation removes global context")
	var recreated: GodecoCommander = GodecoCommander.new_global(&"default", config)
	check(recreated != null and recreated != default_context, "invalidated id can be reused")
	check(GodecoCommander.remove_global(&"default") == OK, "recreated global cleanup")
	var scene: PackedScene = load("res://addons/godeco_commands/examples/console/console.tscn")
	var demo: Node = scene.instantiate()
	demo.set("context_id", &"demo_probe")
	demo.set("context_config", resource_config)
	root.add_child(demo)
	var demo_context: GodecoCommander = GodecoCommander.get_global(&"demo_probe")
	check(demo_context != null and demo_context.get_command(&"discovered") != null, "demo creates configured context")
	check(demo_context.get_command(&"clear") != null, "demo registers clear command")
	var second_demo: Node = scene.instantiate()
	second_demo.set("context_id", &"demo_probe")
	root.add_child(second_demo)
	check(second_demo.get("_context") == demo_context, "demos reuse an existing context")
	var input: LineEdit = demo.get_node("%LineEdit")
	var output: VBoxContainer = demo.get_node("%OutputLines")
	input.text_submitted.emit("/discovered")
	check(output.get_child_count() == 2, "demo executes a discovered prefixed command")
	input.text_submitted.emit("/clear")
	check(output.get_child_count() == 0, "registered clear command clears output")
	demo.free()
	check(demo_context.get_command(&"clear") == null, "demo removes its own clear command")
	second_demo.free()
	check(GodecoCommander.remove_global(&"demo_probe") == OK, "demo context cleanup")
	var local_demo: Node = scene.instantiate()
	local_demo.set("global_context", false)
	local_demo.set("context_id", &"local_demo")
	local_demo.set("context_config", resource_config)
	root.add_child(local_demo)
	var local_context: GodecoCommander = local_demo.get("_context") as GodecoCommander
	check(local_context != null and local_context.get_command(&"discovered") != null, "local demo loads configured providers")
	check(GodecoCommander.get_global(&"local_demo") == null, "local demo does not register globally")
	local_demo.free()
	if failures.is_empty():
		print("MULTI_CONTEXT_PROBE_PASSED")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _echo(context: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new("%s:%s" % [
		context.data.get("source", ""),
		context.get_arg(&"text", ""),
	])


func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
