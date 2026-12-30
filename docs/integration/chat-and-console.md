---
title: Chat and console integration
description: Integrate commands with chat text, suggestions, history, and the demo console.
---

Godeco Commands provides parsing and registration, but ordinary chat rendering and UI state remain project-owned.

## Distinguish chat text from commands

Configure an exact beginning prefix:

```gdscript
var config := GodecoCommandsConfig.new()
config.input_prefix = "/"
var chat_context := GodecoCommander.new(config)
```

Use `is_command()` before `execute()`:

```gdscript
func submit_chat(input: String) -> void:
	if not chat_context.is_command(input):
		send_chat_message(input)
		return

	var result: GodecoCommandResult = chat_context.execute(
		input,
		{ "chat_peer": get_instance_id() },
	)
	if not result.is_ok():
		push_error(result.message)
	elif result.has_message():
		append_command_output(result)
```

An exact prefix is required at the start of input. `is_command()` is false for ordinary text and for text with the prefix elsewhere. Prefix-only input and unterminated quotes produce an error result.

With an empty prefix, `is_command()` is true for nonblank input and false for empty or whitespace-only input.

## Named contexts

Use a named context when several nodes need to share commands:

```gdscript
var chat_config := GodecoCommandsConfig.new()
chat_config.input_prefix = "/"
var chat_context: GodecoCommander = GodecoCommander.new_global(&"chat", chat_config)
```

`get_global(id)` retrieves it. `remove_global(id)` invalidates existing handles and the registry. Invalidating a context makes later execution return an error. Named contexts are isolated from each other and are not project-wide autoloads.

## Suggestions

Create one suggestor for a commander:

```gdscript
var suggestor := GodecoCommandsSuggestor.new(chat_context)
var candidates: PackedStringArray = suggestor.get_suggestions_at(
	"/sa",
	3,
	10,
)
```

The suggestor is prefix-aware. `get_suggestions_at()` accepts optional replacement ranges and caller data:

```gdscript
var replacement: Array[Vector2i] = []
var candidates: PackedStringArray = suggestor.get_suggestions_at(
	text,
	caret_column,
	10,
	replacement,
	{ "chat_peer": peer_id },
)
```

Dynamic argument providers receive the same caller data and originating commander through `GodecoCommandCall`. To apply the latest result, call `apply_suggestion_at()` with the unchanged text and caret:

```gdscript
var edit: GodecoCommandSuggestionEdit = suggestor.apply_suggestion_at(
	text,
	"save",
	caret_column,
)
if edit != null:
	input.text = edit.text
	input.caret_column = edit.position
```

If text, caret, prefix, or context has changed, or the candidate was not in the latest result, application returns `null`.

## Command history

`GodecoCommandHistory` is independent of UI:

```gdscript
var history := GodecoCommandHistory.new(100)
history.add("/help")

var previous: String = history.previous(input.text)
var next: String = history.next(previous)
```

The first `previous()` stores the current draft. `next()` restores the draft after reaching the newest entry. Blank entries are ignored, zero disables storage, and negative limits report an error. Repeated commands replace their older entry by default; pass `GodecoCommandHistory.new(100, true)` to retain duplicates.

## Reference console demo

`addons/godeco_commands/demo/demo-console.tscn` is an example UI, not a framework dependency. It:

- Uses the global context ID `console` by default
- Creates a missing global context or uses a local context
- Registers and removes a UI-specific `clear` command
- Uses Up and Down history navigation
- Applies the first suggestion with Tab
- Escapes plain text and explicitly displays BBCode only for marked results

Set `global_context = false` to create a local context. A demo export of `context_config` can configure discovery and prefix behavior. An existing named context takes precedence over `context_config`.

Define an Input Map action named `console`, or set `input_key_name`, to toggle the demo. A missing action produces a warning. There is no convenience action API.
