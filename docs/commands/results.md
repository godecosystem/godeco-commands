---
title: Results
description: Handle command status, messages, rendering formats, and structured data.
---

## Why commands return a result

Whenever you run a command with `execute()`, Godeco Commands returns a `GodecoCommandResult` telling your game whether the command succeeded, what message to show, and any extra data it produced. Unknown commands and bad input return an error result instead of crashing your game.

## Create a result

Return a `GodecoCommandResult` from your command function. Only the message is required for a normal success reply, and you can also pass a status, display format, and extra data:

```gdscript
return GodecoCommandResult.new(
	"Saved.",
	GodecoCommandResult.Status.OK,
	GodecoCommandResult.Format.PLAIN_TEXT,
	{ "saved_id": 42 },
)
```

| Property | Default | What it does |
| --- | --- | --- |
| `message` | `""` | Text for your chat, console, or log to show |
| `status` | `Status.OK` | `Status.OK` for success or `Status.ERROR` for failure |
| `format` | `Format.PLAIN_TEXT` | Whether `message` is plain text or BBCode |
| `data` | `null` | Optional extra value for your game code to inspect |

## Handle results in your game

Check `is_ok()` and `has_message()` before displaying output, since some commands succeed silently without returning text:

```gdscript
var result: GodecoCommandResult = commander.execute("save")

if result == null:
	push_error("The command returned no result.")
elif not result.is_ok():
	push_error(result.message)
elif result.has_message():
	append_command_output(result)
```

If a command function returns `null`, Godeco Commands automatically wraps it as a successful result with an empty message. Returning any value other than `GodecoCommandResult` or `null` produces an error result.

## Plain text and BBCode

`GodecoCommandResult.Format.PLAIN_TEXT` is the default format, including for the built-in `help` command. Use `GodecoCommandResult.Format.BBCODE` when your command intentionally returns styled BBCode text:

```gdscript
return GodecoCommandResult.new(
	"[b]Saved[/b]",
	GodecoCommandResult.Status.OK,
	GodecoCommandResult.Format.BBCODE,
)
```

> [!IMPORTANT]
> Godeco Commands does not render or sanitize result text for you. If you display results in a `RichTextLabel` with BBCode enabled, escape `[` characters for `Format.PLAIN_TEXT` results and render raw BBCode only for `Format.BBCODE` results—just like the included console example does.

## Return extra data

Use the fourth constructor argument (`data`) when your game code needs structured values alongside—or instead of—a text message:

```gdscript
var result: GodecoCommandResult = commander.execute("save")
if result.is_ok() and result.data is Dictionary:
	var saved_id: int = int(result.data.get("saved_id", -1))
```

Extra data is passed straight through to the caller; the addon does not format or save it.

## Common built-in errors

When Godeco Commands rejects input, it returns `GodecoCommandResult.Status.ERROR` with an explanation in `result.message`. Common causes include:

- Missing the required prefix or submitting blank input
- Unknown command names or an invalid command function
- Unclosed quotes, missing required arguments, extra arguments, or values that cannot be converted
- Values outside an argument's allowed choices, or an invalid default on an optional choice argument
- Running a command whose function belongs to a `Node` that has already left the scene tree

> [!TIP]
> Argument errors automatically include `Usage: <command usage>` in `result.message`. Display the full message so players and testers can see how to fix their input.
