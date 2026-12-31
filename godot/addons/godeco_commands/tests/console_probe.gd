extends Node

## Exercises the public Console API, parsing, config-driven tokens, and direct command execution.
## Run with `godot --headless --path . --script res://addons/godeco_commands/tests/run_probes.gd`.

## Config fixture that scans test providers and overrides Boolean argument tokens.
const CUSTOM_CONFIG_PATH: String = "res://addons/godeco_commands/tests/fixtures/custom.config.tres"

## Built-in help provider script used to test direct provider registration.
const HELP_PROVIDER_PATH: String = "res://addons/godeco_commands/commands/production/help.gd"

## Provider folder registered directly by the directory-registration probe.
const PRODUCTION_COMMAND_PATH: String = "res://addons/godeco_commands/tests/fixtures/production"

## Failures collected until the probe has completed.
var _failures: PackedStringArray = []
var _console: GodecoCommander
var _suggestor: GodecoCommandsSuggestor


## Runs runtime behavior assertions and exits with a probe status.
func _ready() -> void:
	_console = GodecoCommander.new_global(&"default")
	_suggestor = GodecoCommandsSuggestor.new(_console)
	_check_history()
	_check(_console.get_command(&"help") != null, "default help was discovered")
	_check(_console.get_command(&"clear") == null, "UI-specific clear is not a built-in command")
	await _check_demo_console()
	var help_suggestion_found: bool = false
	for command: GodecoCommand in _suggestor.get_suggested_commands("he"):
		if command.name == &"help":
			help_suggestion_found = true
			break
	_check(help_suggestion_found, "fuzzy command suggestions return matching commands")

	var help_result: GodecoCommandResult = _console.execute("help")
	_check(help_result.is_ok() and help_result.message.contains("Available commands"), "help executes")
	_check(_console.execute("? help").is_ok(), "command aliases and help details work")

	var command: GodecoCommand = GodecoCommand.new(&"set_limit")
	command.set_description("Sets the limit.")
	var value_argument: GodecoCommandArgument = GodecoCommandArgument.new(&"value")
	value_argument.set_choices(["30", "60", "No Limit"])
	command.add_argument(value_argument)
	command.add_argument(GodecoCommandArgument.new(&"mode").set_optional())
	command.set_callback(_set_limit)

	var parser: GodecoCommandParser = GodecoCommandParser.new()
	var config: GodecoCommandsConfig = GodecoCommandsConfig.new()
	var context: GodecoCommandCall = GodecoCommandCall.new()
	var bind_error: String = parser.bind(
		command, parser.tokenize("No Limit trailing"), context, config,
	)
	_check(bind_error.is_empty(), "multi-token choice binds")
	_check(context.get_arg(&"value") == "No Limit", "multi-token choice value is preserved")
	_check(context.get_arg(&"mode") == "trailing", "following argument binds")
	var omitted_context: GodecoCommandCall = GodecoCommandCall.new()
	bind_error = parser.bind(command, parser.tokenize("30"), omitted_context, config)
	_check(
		bind_error.is_empty()
		and omitted_context.has_arg(&"mode")
		and not omitted_context.was_provided(&"mode"),
		"context distinguishes defaulted optional values from supplied values",
	)
	var direct_context: GodecoCommandCall = GodecoCommandCall.new()
	direct_context.set_arg(&"value", "45")
	_check(
		command.execute(direct_context).message == "45",
		"a specific command can execute with prepared arguments",
	)

	var suggestions: GodecoCommandArgument = GodecoCommandArgument.new(&"path")
	suggestions.set_suggestions(["res://existing"])
	var unsuggested_token: GodecoCommandTypeResult = suggestions.parse_token(
		"res://new", config,
	)
	_check(unsuggested_token.succeeded, "autocomplete suggestions do not restrict input")
	var default_boolean: GodecoCommandArgument = GodecoCommandArgument.new(
		&"state", GodecoCommandBoolType.new(),
	)
	var true_result: GodecoCommandTypeResult = default_boolean.parse_token(
		"YES", config,
	)
	var false_result: GodecoCommandTypeResult = default_boolean.parse_token(
		"OFF", config,
	)
	_check(
		true_result.succeeded and true_result.value == true,
		"default true tokens remain case-insensitive",
	)
	_check(
		false_result.succeeded and false_result.value == false,
		"default false tokens coerce",
	)

	var boolean_config: GodecoCommandsConfig = GodecoCommandsConfig.new()
	boolean_config.true_tokens = ["enabled"]
	boolean_config.false_tokens = ["disabled"]
	var boolean_command: GodecoCommand = GodecoCommand.new(&"boolean")
	boolean_command.add_argument(GodecoCommandArgument.new(&"state", GodecoCommandBoolType.new()))
	var boolean_context: GodecoCommandCall = GodecoCommandCall.new()
	var boolean_error: String = parser.bind(
		boolean_command, parser.tokenize("ENABLED"), boolean_context, boolean_config,
	)
	_check(boolean_error.is_empty() and boolean_context.get_arg(&"state") == true, "configured true tokens are case-insensitive")
	boolean_context = GodecoCommandCall.new()
	boolean_error = parser.bind(
		boolean_command, parser.tokenize("disabled"), boolean_context, boolean_config,
	)
	_check(boolean_error.is_empty() and boolean_context.get_arg(&"state") == false, "configured false tokens coerce")
	var replaced_token: GodecoCommandTypeResult = boolean_command.arguments[0].parse_token(
		"yes", boolean_config,
	)
	_check(not replaced_token.succeeded, "replaced boolean tokens are no longer accepted")

	var typed_command: GodecoCommand = GodecoCommand.new(&"typed_values")
	typed_command.add_argument(GodecoCommandArgument.new(&"integer", GodecoCommandIntType.new()))
	typed_command.add_argument(GodecoCommandArgument.new(&"number", GodecoCommandFloatType.new()))
	typed_command.add_argument(GodecoCommandArgument.new(&"position", GodecoCommandVector2Type.new()))
	typed_command.add_argument(GodecoCommandArgument.new(&"direction", GodecoCommandVector3Type.new()))
	typed_command.add_argument(GodecoCommandArgument.new(&"rotation", GodecoCommandVector4Type.new()))
	typed_command.add_argument(GodecoCommandArgument.new(&"cell", GodecoCommandVector2iType.new()))
	typed_command.add_argument(GodecoCommandArgument.new(&"grid", GodecoCommandVector3iType.new()))
	typed_command.add_argument(GodecoCommandArgument.new(&"tile", GodecoCommandVector4iType.new()))
	typed_command.add_argument(GodecoCommandArgument.new(&"tint", GodecoCommandColorType.new()))
	var typed_context: GodecoCommandCall = GodecoCommandCall.new()
	var typed_error: String = parser.bind(
		typed_command,
		parser.tokenize("12 2.5 1,2 1,2,3 1,2,3,4 5,6 7,8,9 1,2,3,4 #ff0000"),
		typed_context,
		config,
	)
	_check(typed_error.is_empty(), "built-in argument converters parse typed values")
	_check(typed_context.get_arg(&"integer") == 12, "integer converter returns int")
	_check(typed_context.get_arg(&"number") == 2.5, "float converter returns float")
	_check(typed_context.get_arg(&"position") == Vector2(1.0, 2.0), "Vector2 converter parses components")
	_check(typed_context.get_arg(&"direction") == Vector3(1.0, 2.0, 3.0), "Vector3 converter parses components")
	_check(typed_context.get_arg(&"rotation") == Vector4(1.0, 2.0, 3.0, 4.0), "Vector4 converter parses components")
	_check(typed_context.get_arg(&"cell") == Vector2i(5, 6), "Vector2i converter parses integer components")
	_check(typed_context.get_arg(&"grid") == Vector3i(7, 8, 9), "Vector3i converter parses integer components")
	_check(typed_context.get_arg(&"tile") == Vector4i(1, 2, 3, 4), "Vector4i converter parses integer components")
	_check(typed_context.get_arg(&"tint") == Color.RED, "Color converter parses hexadecimal colors")

	var custom_type_command: GodecoCommand = GodecoCommand.new(&"custom_type")
	custom_type_command.add_argument(
		GodecoCommandArgument.new(&"value", GodecoTestUppercaseType.new()),
	)
	var custom_type_context: GodecoCommandCall = GodecoCommandCall.new()
	var custom_type_error: String = parser.bind(
		custom_type_command, parser.tokenize("hello"), custom_type_context, config,
	)
	_check(
		custom_type_error.is_empty() and custom_type_context.get_arg(&"value") == "HELLO",
		"custom converter types parse project-specific values",
	)

	var variadic: GodecoCommandArgument = GodecoCommandArgument.new(&"items").set_variadic()
	var variadic_command: GodecoCommand = GodecoCommand.new(&"collect")
	variadic_command.add_argument(variadic)
	var variadic_context: GodecoCommandCall = GodecoCommandCall.new()
	var variadic_error: String = parser.bind(
		variadic_command, parser.tokenize("one two three"), variadic_context, config,
	)
	_check(variadic_error.is_empty(), "variadic argument binds remaining tokens")
	_check(variadic_context.get_arg(&"items") == ["one", "two", "three"], "variadic tokens are collected")

	var custom_config: GodecoCommandsConfig = load(CUSTOM_CONFIG_PATH) as GodecoCommandsConfig
	_check(custom_config != null, "custom config loads")
	if custom_config == null:
		get_tree().quit(1)
		return
	var custom: GodecoCommander = GodecoCommander.new(custom_config)
	var custom_suggestor := GodecoCommandsSuggestor.new(custom)
	_check(custom.get_command(&"nested_command") != null, "custom folders scan recursively")
	_check(custom.execute("second_nested_command").message == "nested", "one provider registers multiple commands")
	_check(custom.get_command(&"dev_command") != null, "all configured folders are scanned")
	_check(custom.execute("nested_command").message == "nested", "provider-created command executes")
	_check(custom.execute("dev_command").message == "dev", "dev provider executes")
	_check(custom.get_command(&"help") == null, "configured folders replace defaults")
	_check(_console.get_command(&"dev_command") == null, "registries are isolated")
	var custom_suggestion_found: bool = false
	for suggested_command: GodecoCommand in custom_suggestor.get_suggested_commands("dev"):
		if suggested_command.name == &"dev_command":
			custom_suggestion_found = true
			break
	_check(custom_suggestion_found, "custom registry returns fuzzy command suggestions")

	var runtime_boolean_command: GodecoCommand = GodecoCommand.new(&"boolean")
	runtime_boolean_command.add_argument(
		GodecoCommandArgument.new(&"state", GodecoCommandBoolType.new()),
	)
	runtime_boolean_command.set_callback(_return_boolean)
	custom.register_command(runtime_boolean_command)
	_check(custom.get_command(&"boolean") == runtime_boolean_command, "Boolean commands can be registered")
	_check(custom.execute("boolean ENABLED").message == "true", "runtime uses configured true tokens")
	_check(custom.execute("boolean disabled").message == "false", "runtime uses configured false tokens")
	_check(not custom.execute("boolean yes").is_ok(), "runtime rejects default tokens replaced by config")

	_check(custom.register_command(GodecoCommand.new(&"missing_callback")) != OK, "missing callback registration fails")
	_check(custom.get_command(&"missing_callback") == null, "commands require a callback")
	_check(custom.register_command(command) == OK, "direct registration succeeds")
	_check(custom.get_command(&"set_limit") == command, "commands can be registered directly")
	_check(custom.execute("set_limit 60").message == "60", "directly registered callback executes")
	_check(custom.register_command(command) != OK, "duplicate registration fails")
	_check(custom.get_command(&"set_limit") == command, "duplicate command names are rejected")

	var fullscreen: GodecoCommand = GodecoCommand.new(&"fullscreen")
	fullscreen.set_aliases([&"screenmode"])
	fullscreen.add_argument(GodecoCommandArgument.new(&"value", GodecoCommandBoolType.new()).set_optional())
	fullscreen.set_callback(_return_boolean)
	custom.register_command(fullscreen)
	_check(custom.get_command(&"fullscreen") == fullscreen, "suggestion test command registers")
	_check(not _suggestor.get_suggestions_at("fullscreen", 10).has("fullscreen"), "suggestors use their own console registry")
	_check(custom_suggestor.get_suggestion_range_at("fullscreen en", 13) == Vector2i(11, 13), "custom suggestor uses its console for replacement ranges")
	var default_fullscreen: GodecoCommand = GodecoCommand.new(&"probe_fullscreen")
	default_fullscreen.add_argument(GodecoCommandArgument.new(&"value", GodecoCommandBoolType.new()).set_optional())
	default_fullscreen.set_callback(_return_boolean)
	_console.register_command(default_fullscreen)
	_check(_console.get_command(&"probe_fullscreen") == default_fullscreen, "default Boolean suggestion command registers")
	var default_suggestions: PackedStringArray = _suggestor.get_suggestions_at("probe_fullscreen ", 17)
	_check(default_suggestions.has("true") and default_suggestions.has("false"), "default Boolean tokens are suggested")
	_check(custom_suggestor.get_suggestions_at("screen", 6).has("fullscreen"), "substring fuzzy-matches command names")
	_check(custom_suggestor.get_suggestions_at("screen", 6).has("screenmode"), "command aliases are suggested")
	_check(custom_suggestor.get_suggestions_at("fullscreen ", 11) == PackedStringArray(["disabled", "enabled"]), "Boolean suggestions use configured tokens")
	_check(custom_suggestor.get_suggestions_at("screenmode en", 13).has("enabled"), "aliases resolve argument suggestions")
	_check(custom_suggestor.get_suggestions_at("fullscreen en trailing", 13).has("enabled"), "caret ignores following text")
	_check(custom_suggestor.get_suggestions_at("fullscreen \"ena", 15).has("enabled"), "unfinished quoted arguments suggest values")
	_check(custom_suggestor.get_suggestions_at("fullscreen enabled ", 19).is_empty(), "completed command has no further suggestions")
	_check(custom_suggestor.get_suggestions_at("missing ", 8).is_empty(), "unknown command has no argument suggestions")
	_check(custom_suggestor.get_suggestions_at("screen", 6, 1).size() == 1, "suggestion limit is applied")
	_check(custom_suggestor.get_suggestions_at("screen", 6, 0).is_empty(), "zero suggestion limit is empty")
	_check(custom_suggestor.get_suggestions_at("set_limit No Li", 15).has("No Limit"), "multi-token choices suggest an incomplete value")

	var dynamic: GodecoCommand = GodecoCommand.new(&"dynamic")
	dynamic.add_argument(GodecoCommandArgument.new(&"count", GodecoCommandIntType.new()))
	dynamic.add_argument(GodecoCommandArgument.new(&"target").set_suggestion_provider(_dynamic_suggestions))
	dynamic.set_callback(_set_limit)
	custom.register_command(dynamic)
	_check(custom.get_command(&"dynamic") == dynamic, "dynamic suggestion command registers")
	_check(custom_suggestor.get_suggestions_at("dynamic 42 ", 11).has("forty-two"), "dynamic suggestions receive typed previous arguments")
	_check(custom_suggestor.get_suggestions_at("dynamic invalid ", 16).is_empty(), "invalid previous arguments do not invoke suggestions")
	_check(custom_suggestor.get_suggestions_at("dynamic 42 \"forty", 17).has("forty-two"), "dynamic suggestions support quoted input")

	var after_choice: GodecoCommand = GodecoCommand.new(&"after_choice")
	after_choice.add_argument(GodecoCommandArgument.new(&"mode").set_choices(["No", "No Limit", "30"]))
	after_choice.add_argument(GodecoCommandArgument.new(&"target").set_suggestion_provider(_choice_suggestions))
	after_choice.set_callback(_set_limit)
	custom.register_command(after_choice)
	_check(custom.get_command(&"after_choice") == after_choice, "multi-token suggestion command registers")
	_check(custom_suggestor.get_suggestions_at("after_choice No Li", 18).has("No Limit"), "longer choices can extend a shorter valid choice")
	_check(custom_suggestor.get_suggestions_at("after_choice No Limit ", 22).has("selected"), "completed multi-token choice supplies context")
	_check(custom_suggestor.get_suggestions_at("after_choice \"No Limit\" ", 24).has("selected"), "quoted choice supplies context")

	var repeated: GodecoCommand = GodecoCommand.new(&"repeated")
	repeated.add_argument(GodecoCommandArgument.new(&"items").set_variadic().set_suggestion_provider(_variadic_suggestions))
	repeated.set_callback(_set_limit)
	custom.register_command(repeated)
	_check(custom.get_command(&"repeated") == repeated, "variadic suggestion command registers")
	_check(custom_suggestor.get_suggestions_at("repeated first ", 15).has("second"), "variadic suggestions receive prior values")

	var alias_conflict: GodecoCommand = GodecoCommand.new(&"another_command")
	alias_conflict.set_aliases([&"dev_command"])
	alias_conflict.set_callback(_set_limit)
	_check(custom.register_command(alias_conflict) != OK, "conflicting alias registration fails")
	_check(custom.get_command(&"dev_command") != alias_conflict, "aliases cannot shadow command names")
	_check(custom.get_command(&"another_command") == null, "failed registration is atomic")

	var help_script: GDScript = load(HELP_PROVIDER_PATH) as GDScript
	var help_provider: RefCounted = help_script.new() as RefCounted
	var help_commands: Array = help_provider.call("get_commands", custom)
	custom.register_command(help_commands[0])
	_check(custom.get_command(&"help") != null, "provider-created command can be registered directly")
	var directory_registry: GodecoCommander = GodecoCommander.new()
	_check(directory_registry.register_from_directory(PRODUCTION_COMMAND_PATH) == OK, "directory registration succeeds")
	_check(directory_registry.get_command(&"nested_command") != null, "directory registration finds providers")
	_check(directory_registry.register_from_directory("invalid-path") == ERR_INVALID_PARAMETER, "invalid directory path fails")
	_check(directory_registry.register_from_directory("res://missing-console-probe-directory") == OK, "missing directory is skipped")
	_check(directory_registry.register_from_directory(HELP_PROVIDER_PATH) == ERR_CANT_OPEN, "a file is not a command directory")
	var configured_registry: GodecoCommandRegistry = GodecoCommandRegistry.new()
	var discovery_paths: Array[String] = ["res://missing-configured-probe-directory", PRODUCTION_COMMAND_PATH]
	_check(configured_registry.register_from_directories(discovery_paths) == OK, "missing configured directory is skipped")
	_check(configured_registry.get_command(&"nested_command") != null, "discovery continues after a missing directory")
	var discovery_config: GodecoCommandsConfig = GodecoCommandsConfig.new()
	discovery_config.command_paths = discovery_paths
	var configured_commander: GodecoCommander = GodecoCommander.new(discovery_config)
	_check(configured_commander.get_command(&"nested_command") != null, "commander loads commands after a missing directory")
	var invalid_paths: Array[String] = ["invalid-path", "res://missing-configured-probe-directory"]
	_check(configured_registry.register_from_directories(invalid_paths) == ERR_INVALID_PARAMETER, "missing directory does not hide invalid paths")
	var bad_provider_paths: Array[String] = [
		"res://addons/godeco_commands/tests/invalid_command_scripts/signature",
		PRODUCTION_COMMAND_PATH,
	]
	discovery_config.command_paths = bad_provider_paths
	var partially_loaded: GodecoCommander = GodecoCommander.new(discovery_config)
	_check(partially_loaded.get_command(&"nested_command") != null, "commander continues after an invalid provider")

	var optional_command: GodecoCommand = GodecoCommand.new(&"optional_pair")
	optional_command.add_argument(GodecoCommandArgument.new(&"first").set_optional())
	optional_command.add_argument(GodecoCommandArgument.new(&"second").set_optional())
	optional_command.set_callback(_set_limit)
	custom.register_command(optional_command)
	_check(custom.get_command(&"optional_pair") == optional_command, "multiple trailing optional arguments are accepted")
	_check(custom.execute("optional_pair one two").is_ok(), "multiple optional arguments bind")
	var invalid_order: GodecoCommand = GodecoCommand.new(&"invalid_order")
	invalid_order.add_argument(GodecoCommandArgument.new(&"first").set_optional())
	invalid_order.add_argument(GodecoCommandArgument.new(&"second"))
	invalid_order.set_callback(_set_limit)
	_check(custom.register_command(invalid_order) != OK, "invalid argument order registration fails")
	_check(custom.get_command(&"invalid_order") == null, "required arguments cannot follow optional ones")

	if _failures.is_empty():
		print("GODECO_CONSOLE_PROBE_PASSED")
		get_tree().quit(0)
		return
	for failure: String in _failures:
		push_error("Godeco Commands probe: %s" % failure)
	get_tree().quit(1)


## Exercises the example scene's input signals and output.
func _check_demo_console() -> void:
	var scene: PackedScene = load("res://addons/godeco_commands/examples/console/console.tscn") as PackedScene
	if scene == null:
		_check(false, "demo console scene loads")
		return
	var demo: PanelContainer = scene.instantiate() as PanelContainer
	if demo == null:
		_check(false, "demo console instantiates")
		return
	demo.set("context_id", &"default")
	var toggle_action: StringName = &"godeco_commands_probe_toggle"
	if InputMap.has_action(toggle_action):
		_check(false, "demo toggle probe action is available")
		demo.free()
		return
	demo.set("input_key_name", toggle_action)
	get_window().size = Vector2i(640, 480)
	add_child(demo)
	var toggle: InputEventAction = InputEventAction.new()
	toggle.action = toggle_action
	toggle.pressed = true
	demo.call("_input", toggle)
	_check(not demo.visible, "missing toggle action is ignored")
	InputMap.add_action(toggle_action)
	demo.call("_input", toggle)
	_check(demo.visible, "configured action opens the demo")
	demo.call("_input", toggle)
	_check(not demo.visible, "configured action closes the demo")
	demo.call("_input", toggle)
	demo.set_anchors_preset(Control.PRESET_TOP_LEFT)
	demo.size = Vector2(400, 150)
	demo.position = Vector2(20, 20)
	var input: LineEdit = demo.get_node("%LineEdit") as LineEdit
	var lines: VBoxContainer = demo.get_node("%OutputLines") as VBoxContainer
	var scroll: ScrollContainer = demo.get_node("%ScrollContainer") as ScrollContainer
	var suggestion_panel: ScrollContainer = demo.get_node("%SuggestionsPanel") as ScrollContainer
	var suggestions_box: VBoxContainer = demo.get_node("%SuggestionsVBox") as VBoxContainer
	var clear_button: Button = demo.get_node("%ClearButton") as Button
	_check(not demo.is_processing(), "demo does not poll for suggestions")

	var suggestion_command: GodecoCommand = GodecoCommand.new(&"zzfullscreen")
	suggestion_command.add_argument(GodecoCommandArgument.new(&"enabled", GodecoCommandBoolType.new()).set_optional())
	suggestion_command.set_callback(_return_boolean)
	_console.register_command(suggestion_command)
	_check(_console.get_command(&"zzfullscreen") == suggestion_command, "demo suggestion command registers")
	input.text = "screen"
	input.caret_column = input.text.length()
	input.text_changed.emit(input.text)
	await get_tree().process_frame
	await get_tree().process_frame
	var command_button: Button = _find_suggestion(suggestions_box, "zzfullscreen")
	_check(suggestion_panel.visible and command_button != null, "demo displays fuzzy suggestions")
	if command_button != null:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = command_button.global_position + command_button.size / 2.0
		click.global_position = click.position
		click.pressed = true
		Input.parse_input_event(click)
		click = click.duplicate() as InputEventMouseButton
		click.pressed = false
		Input.parse_input_event(click)
		await get_tree().process_frame
	_check(input.text == "zzfullscreen " and input.caret_column == input.text.length(), "command selection adds a space for its argument")
	_check(suggestion_panel.visible and _click_suggestion(suggestions_box, "true"), "demo displays clickable Boolean suggestions")
	_check(input.text == "zzfullscreen true" and not suggestion_panel.visible, "argument selection fills and hides the panel")
	_check(_console.execute(input.text).is_ok(), "selected Boolean command executes")
	_check(_suggestor.get_suggestion_range_at("zzfullscreen true", 0) == Vector2i(0, 12), "completion at the start replaces the existing command")
	input.caret_column = "zzfullscreen ".length()
	input.text_changed.emit(input.text)
	await get_tree().process_frame
	_check(_click_suggestion(suggestions_box, "false"), "argument can be selected at the beginning of a token")
	_check(input.text == "zzfullscreen false", "completion replaces the argument at the caret")

	input.text = "zzfullscreen tr"
	input.caret_column = input.text.length()
	input.text_changed.emit(input.text)
	input.grab_focus()
	input.edit()
	await get_tree().process_frame
	_check(_find_suggestion(suggestions_box, "true") != null, "partial argument suggests true")
	var home: InputEventKey = InputEventKey.new()
	home.keycode = KEY_HOME
	home.pressed = true
	Input.parse_input_event(home)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(input.caret_column == 0 and not suggestion_panel.visible, "keyboard caret movement hides suggestions at the start")
	var end_key: InputEventKey = InputEventKey.new()
	end_key.keycode = KEY_END
	end_key.pressed = true
	Input.parse_input_event(end_key)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(input.caret_column == input.text.length() and _find_suggestion(suggestions_box, "true") != null, "returning the caret refreshes argument suggestions")
	var caret_click: InputEventMouseButton = InputEventMouseButton.new()
	caret_click.button_index = MOUSE_BUTTON_LEFT
	caret_click.position = input.global_position + Vector2(9, input.size.y / 2.0)
	caret_click.global_position = caret_click.position
	caret_click.pressed = true
	Input.parse_input_event(caret_click)
	caret_click = caret_click.duplicate() as InputEventMouseButton
	caret_click.pressed = false
	Input.parse_input_event(caret_click)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(input.caret_column == 0 and not suggestion_panel.visible, "mouse caret movement hides suggestions at the start")

	input.text = "zzfullscreen false"
	input.caret_column = 6
	input.text_changed.emit(input.text)
	await get_tree().process_frame
	_check(_click_suggestion(suggestions_box, "zzfullscreen"), "command can be selected in the middle of input")
	_check(input.text == "zzfullscreen false", "completion replaces the whole token without losing later arguments")
	_check(input.caret_column == "zzfullscreen".length(), "completion leaves the caret after the inserted command")

	var choices: GodecoCommand = GodecoCommand.new(&"demo_choices")
	choices.add_argument(GodecoCommandArgument.new(&"value").set_choices(["No Limit", "High Quality"]))
	choices.add_argument(GodecoCommandArgument.new(&"next").set_optional())
	choices.set_callback(_set_limit)
	_console.register_command(choices)
	_check(_console.get_command(&"demo_choices") == choices, "demo choice command registers")
	input.text = "demo_choices No Li"
	input.caret_column = input.text.length()
	input.text_changed.emit(input.text)
	await get_tree().process_frame
	_check(_click_suggestion(suggestions_box, "No Limit"), "multi-word choice appears in panel")
	_check(input.text == "demo_choices \"No Limit\"", "completion replaces and quotes a multi-word choice")
	_check(_console.execute(input.text).message == "No Limit", "completed multi-word choice executes")
	input.text = "demo_choices No Limit trailing"
	input.caret_column = input.text.find("Limit") + 2
	input.text_changed.emit(input.text)
	await get_tree().process_frame
	_check(_click_suggestion(suggestions_box, "No Limit"), "multi-word choice can be selected in the middle")
	_check(input.text == "demo_choices \"No Limit\" trailing", "multi-word completion preserves later arguments")
	input.text = "demo_choices \"High Qu"
	input.caret_column = input.text.length()
	input.text_changed.emit(input.text)
	await get_tree().process_frame
	_check(_click_suggestion(suggestions_box, "High Quality"), "quoted partial choice appears in panel")
	_check(input.text == "demo_choices \"High Quality\"", "completion replaces an unfinished quoted token")

	var similar: GodecoCommand = GodecoCommand.new(&"demo_similar")
	similar.add_argument(GodecoCommandArgument.new(&"first").set_suggestions(["blue sky"]))
	similar.add_argument(GodecoCommandArgument.new(&"second").set_suggestions(["blue sky"]))
	similar.set_callback(_empty_result)
	_console.register_command(similar)
	_check(_console.get_command(&"demo_similar") == similar, "demo similar-argument command registers")
	input.text = "demo_similar blue sk"
	input.caret_column = input.text.length()
	input.text_changed.emit(input.text)
	await get_tree().process_frame
	_check(_click_suggestion(suggestions_box, "blue sky"), "later argument suggestion appears")
	_check(input.text == "demo_similar blue \"blue sky\"", "completion preserves a similar previous argument")

	input.text = "   "
	input.caret_column = input.text.length()
	input.text_changed.emit(input.text)
	await get_tree().process_frame
	_check(not suggestion_panel.visible, "blank input hides suggestions")
	input.text = "not_a_real_command"
	input.caret_column = input.text.length()
	input.text_changed.emit(input.text)
	await get_tree().process_frame
	_check(not suggestion_panel.visible, "demo hides absent suggestions")
	_check(_suggestor.get_suggestion_range_at("unknown ", 8) == Vector2i(-1, -1), "missing suggestions have no replacement range")
	input.text = "zzfull"
	input.caret_column = input.text.length()
	input.text_changed.emit(input.text)
	clear_button.pressed.emit()
	_check(input.text.is_empty() and not suggestion_panel.visible and not clear_button.visible, "clear button removes suggestions and input")

	input.text = "   "
	input.text_submitted.emit(input.text)
	_check(input.text.is_empty() and lines.get_child_count() == 0, "demo ignores blank submissions")
	input.text = "help"
	input.text_submitted.emit(input.text)
	_check(input.text.is_empty() and lines.get_child_count() == 2, "demo submits commands and clears the input")
	var header: RichTextLabel = lines.get_child(0) as RichTextLabel
	var output: RichTextLabel = lines.get_child(1) as RichTextLabel
	_check(header != null and header.text == "$ help", "demo displays the submitted command")
	_check(output != null and output.text.contains("Available commands"), "demo displays plain help text")

	input.text = "[b]unknown"
	input.text_submitted.emit(input.text)
	var escaped_header: RichTextLabel = lines.get_child(2) as RichTextLabel
	var error: RichTextLabel = lines.get_child(3) as RichTextLabel
	_check(escaped_header.text == "$ [lb]b]unknown", "demo escapes submitted text")
	_check(error.text.contains("Unknown command") and error.has_theme_color_override("default_color"), "demo displays command errors")
	var silent: GodecoCommand = GodecoCommand.new(&"demo_silent").set_callback(_null_result)
	_console.register_command(silent)
	_check(_console.get_command(&"demo_silent") == silent, "demo silent command registers")
	input.text_submitted.emit("demo_silent")
	_check(lines.get_child_count() == 5, "demo does not create an empty result label")
	for index: int in 20:
		input.text_submitted.emit("unknown_%d" % index)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_check(output.get_parsed_text().contains("Available commands"), "demo renders help output as text")
	_check(escaped_header.get_parsed_text() == "$ [b]unknown", "demo renders submitted brackets literally")
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	_check(bar.max_value > bar.page and is_equal_approx(bar.value, bar.max_value - bar.page), "demo scrolls to the latest output")
	scroll.scroll_vertical = int((bar.max_value - bar.page) / 2.0)
	var reading_position: int = scroll.scroll_vertical
	input.text_submitted.emit("unknown_while_reading")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_check(scroll.scroll_vertical == reading_position, "new output preserves a scrolled-up position")
	scroll.scroll_vertical = int(bar.max_value)
	input.text_submitted.emit("unknown_at_bottom")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_check(is_equal_approx(bar.value, bar.max_value - bar.page), "returning to the bottom resumes following output")
	var previous_max: float = bar.max_value
	demo.call("_append_line", "Output added independently of a command")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_check(bar.max_value > previous_max and is_equal_approx(bar.value, bar.max_value - bar.page), "scrollbar changes follow independently added output")
	input.text_submitted.emit("unknown_before_scrolling_up")
	scroll.scroll_vertical = 0
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_check(scroll.scroll_vertical == 0, "scrolling up before layout finishes cancels following output")
	input.text_submitted.emit("clear")
	_check(lines.get_child_count() == 0, "demo handles clear locally")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	for index: int in 20:
		input.text_submitted.emit("after_clear_%d" % index)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_check(bar.max_value > bar.page and is_equal_approx(bar.value, bar.max_value - bar.page), "clearing scrolled-up output resumes following new output")
	input.text_submitted.emit("clear")
	input.text = "draft"
	var up: InputEventKey = InputEventKey.new()
	up.keycode = KEY_UP
	up.pressed = true
	input.gui_input.emit(up)
	_check(input.text == "clear", "demo recalls command history")
	var down: InputEventKey = InputEventKey.new()
	down.keycode = KEY_DOWN
	down.pressed = true
	input.gui_input.emit(down)
	_check(input.text == "draft", "demo restores the history draft")
	input.text = "zzfull"
	input.caret_column = input.text.length()
	input.text_changed.emit(input.text)
	await get_tree().process_frame
	var tab: InputEventKey = InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	input.gui_input.emit(tab)
	_check(input.text == "zzfullscreen ", "tab completes the first suggestion")
	demo.queue_free()
	InputMap.erase_action(toggle_action)


func _click_suggestion(box: VBoxContainer, value: String) -> bool:
	var button: Button = _find_suggestion(box, value)
	if button != null:
		button.pressed.emit()
		return true
	return false


func _find_suggestion(box: VBoxContainer, value: String) -> Button:
	for child: Node in box.get_children():
		var button: Button = child as Button
		if button != null and button.text == value:
			return button
	return null


## Checks bounded history, navigation, and draft preservation.
func _check_history() -> void:
	var history: GodecoCommandHistory = GodecoCommandHistory.new(2)
	_check(history.previous("draft") == "draft" and history.next("draft") == "draft", "empty history preserves input")
	history.add("first")
	history.add("second")
	history.add("third")
	history.add("   ")
	_check(history.previous("unfinished") == "third", "history starts with the most recent command")
	_check(history.previous("third") == "second", "history discards entries beyond its limit")
	_check(history.previous("second") == "second", "history stops at the oldest entry")
	_check(history.next("second") == "third", "history navigates toward newer entries")
	_check(history.next("edited command") == "unfinished", "history restores the original draft")
	_check(history.next("updated draft") == "updated draft", "next at the draft preserves current input")
	_check(history.previous("new draft") == "third", "a new history traversal captures a new draft")
	history.add("  submitted  ")
	_check(history.previous("another draft") == "  submitted  ", "submission resets navigation and preserves text")
	history.add("  submitted  ")
	_check(history.previous("") == "  submitted  " and history.previous("") == "third", "repeating the newest command does not evict other entries")
	history.clear()
	_check(history.previous("draft after clear") == "draft after clear", "clearing history resets navigation")
	history.add("test")
	history.add("testing")
	history.add("test")
	_check(history.previous("draft") == "test", "repeated command becomes the newest entry")
	_check(history.previous("test") == "testing", "repeating an older command preserves other entries")
	_check(history.previous("testing") == "testing", "repeated command has no older duplicate")
	_check(history.next("testing") == "test" and history.next("test") == "draft", "deduplicated history restores the draft")
	var duplicates: GodecoCommandHistory = GodecoCommandHistory.new(3, true)
	duplicates.add("test")
	duplicates.add("testing")
	duplicates.add("test")
	_check(
		duplicates.previous("") == "test"
		and duplicates.previous("") == "testing"
		and duplicates.previous("") == "test",
		"allowing duplicates retains repeated commands",
	)
	duplicates.add("other")
	_check(
		duplicates.previous("") == "other"
		and duplicates.previous("") == "test"
		and duplicates.previous("") == "testing",
		"history with duplicates still respects its limit",
	)
	var disabled: GodecoCommandHistory = GodecoCommandHistory.new(0)
	disabled.add("command")
	_check(disabled.previous("draft") == "draft", "zero history limit disables storage")
	var independent: GodecoCommandHistory = GodecoCommandHistory.new()
	_check(independent.previous("other draft") == "other draft", "history instances are independent")


## Returns the value argument so parser and direct invocation behavior can be asserted.
func _set_limit(context: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new(String(context.get_arg(&"value", "")))


## Returns the configured Boolean argument as visible text.
func _return_boolean(context: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new(str(context.get_arg(&"state")))


func _empty_result(_context: GodecoCommandCall) -> GodecoCommandResult:
	return GodecoCommandResult.new()


func _null_result(_context: GodecoCommandCall) -> GodecoCommandResult:
	return null


func _dynamic_suggestions(context: GodecoCommandCall) -> PackedStringArray:
	return ["forty-two"] if context.get_arg(&"count") == 42 else []


func _choice_suggestions(context: GodecoCommandCall) -> PackedStringArray:
	return ["selected"] if context.get_arg(&"mode") == "No Limit" else []


func _variadic_suggestions(context: GodecoCommandCall) -> PackedStringArray:
	return ["second"] if context.get_arg(&"items") == ["first"] else []


## Records failed assertions for reporting after the full probe runs.
func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures.append(description)
