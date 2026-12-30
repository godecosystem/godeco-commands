---
title: Results
description: Handle command status, messages, rendering formats, and structured data.
---

Every `execute()` call returns a `GodecoCommandResult`. There is no command-not-found or validation exception path: failures are represented in the result status and message.

## Create a result

```gdscript
return GodecoCommandResult.new(
	"Saved.",
	GodecoCommandResult.Status.OK,
	GodecoCommandResult.Format.PLAIN_TEXT,
	{ "saved_id": 42 },
)
```

The constructor arguments are message, status, format, and optional structured data.

| Member | Default | Purpose |
| --- | --- | --- |
| `message` | `""` | User-facing or program-facing text |
| `status` | `Status.OK` | `OK` or `ERROR` |
| `format` | `Format.PLAIN_TEXT` | Plain text or BBCode |
| `data` | `null` | Optional caller-specific structured value |

## Handle results

```gdscript
var result: GodecoCommandResult = context.execute("save")

if result == null:
	push_error("The command returned no result.")
elif not result.is_ok():
	push_error(result.message)
elif result.has_message():
	append_command_output(result)
```

Use `is_ok()` and `has_message()` instead of assuming every successful command has output.

Returning `null` from a callback creates a successful result with no message. Returning a non-`GodecoCommandResult` value produces an error result.

## Formats

`GodecoCommandResult.Format.PLAIN_TEXT` is the default. Plain text does not gain rich-text behavior through the framework.

Use `Format.BBCODE` only when your client explicitly implements BBCode rendering:

```gdscript
return GodecoCommandResult.new(
	"[b]Saved[/b]",
	GodecoCommandResult.Status.OK,
	GodecoCommandResult.Format.BBCODE,
)
```

The framework does not render or sanitize result text for UI clients. RichTextLabel output must be escaped or interpret the format according to project rules. The bundled demo escapes plain-text `[`, appending BBCode only when the result format is `BBCODE`.

## Structured data

The fourth constructor argument is `Variant` data for clients that need values in addition to display text:

```gdscript
var result: GodecoCommandResult = context.execute("save")
if result.is_ok() and result.data is Dictionary:
	var id: int = int(result.data.get("saved_id", -1))
```

Structured data does not replace the status or message and is not serialized or formatted by the framework.

## Built-in error cases

Common failures include missing prefixes, blank input, unknown commands, invalid callbacks, unterminated quotes, missing required arguments, failed type conversion, invalid choice values, too many arguments, invalid optional defaults, and freed callback targets.

Binding errors append `Usage: <command usage>` to the message. Callers should display or log the complete message and handle `Status.ERROR` explicitly.
