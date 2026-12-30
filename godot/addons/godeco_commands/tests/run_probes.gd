extends SceneTree

## Launches the Console probe scene in a separate headless Godot process.
## Run from the development project root with `godot --headless --path . --script res://addons/godeco_commands/tests/run_probes.gd`.

## Scene that runs the command API assertions.
const SCENE_PATH: String = "res://addons/godeco_commands/tests/console_probe.tscn"

## Marker printed only after every assertion passes.
const SUCCESS_MARKER: String = "GODECO_CONSOLE_PROBE_PASSED"


## Starts the isolated probe process and verifies its output and exit status.
func _initialize() -> void:
	var output: Array = []
	var exit_code: int = OS.execute(OS.get_executable_path(), [
		"--headless",
		"--path", ProjectSettings.globalize_path("res://"),
		"--quit-after", "300",
		SCENE_PATH,
	], output, true)
	var text: String = "\n".join(output)
	print(text)
	if (
		exit_code != 0
		or not text.contains(SUCCESS_MARKER)
		or not text.contains("command directory does not exist: 'res://missing-console-probe-directory'")
		or not text.contains("command directory does not exist: 'res://missing-configured-probe-directory'")
		or not text.contains("WARNING: Godeco Commands: command script must extend GodecoCommandProvider")
		or not text.contains("WARNING: Godeco Commands: failed to load configured command scripts")
		or text.contains("ERROR: Godeco Commands:")
		or text.contains("ERROR: The InputMap action")
	):
		push_error("Godeco Commands probe failed (exit code %d)." % exit_code)
		quit(1)
		return
	quit(0)
