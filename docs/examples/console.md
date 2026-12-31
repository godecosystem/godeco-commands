---
title: Console
description: A drop-down developer console you can open with a key.
---

## Try the console

Click the button, or click the preview and press `` ` `` to open the console. Type `help` and press `Enter`, press `Tab` to accept the first suggestion, and `Up` or `Down` to bring back earlier commands.

<!-- godeco:example -->
[Console](../../godot/addons/godeco_commands/examples/console/console_example.tscn)

## Add it to your game

1. In the **FileSystem** dock, open `addons/godeco_commands/examples/console/`.
2. Drag a console scene into your scene:
   - `console_unstyled.tscn` uses your project's theme.
   - `console.tscn` comes with its own dark styling.
3. Open **Project > Project Settings > Input Map**, add an action named `console`, and give it a key such as `` ` ``.

The console starts hidden. You can also show or hide it from code:

```gdscript
$Console.toggle()
```

| Inspector property | Default | Purpose |
| --- | --- | --- |
| `context_id` | `&"console"` | Global commander ID used when `global_context` is `true` |
| `context_config` | `null` | Optional `GodecoCommandsConfig` used if the console creates a new commander |
| `global_context` | `true` | Set to `false` to give the console its own local commander |
| `input_key_name` | `&"console"` | Input Map action name that shows or hides the console |
| `error_color` | Light red | Text color for failed commands |

If a shared commander with `context_id` already exists before the console enters the scene tree, the console reuses it instead of applying `context_config`.

The console registers a `clear` command, escapes plain text, and renders BBCode only for `Format.BBCODE` results.
