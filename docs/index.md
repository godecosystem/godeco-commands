---
title: Godeco Commands
description: Run text commands with typed arguments in Godot.
---

## Why use Godeco Commands

When your game needs chat commands like `/whisper Ada hello`, cheat codes like `heal 50`, or a developer console, writing text-parsing and error-checking code by hand gets tedious fast. Godeco Commands handles that work for you.

You define what each command expects, pass in the player's text, and get back a structured result. Your game stays in full control of the chat box, console, or screen that shows the output.

## Where to start

New to the addon? Read the [Introduction](./getting-started/introduction.md) first, then follow the [Quick Start](./getting-started/installation.md) to run your first command in Godot 4.8.

## Guide overview

| Section | What you will learn |
| --- | --- |
| [Introduction](./getting-started/introduction.md) | What the addon does, core concepts, and a minimal example |
| [Quick Start](./getting-started/installation.md) | Install the addon and run your first command |
| [Command Definitions](./commands/definitions.md) | Create, register, update, and remove commands |
| [Arguments](./commands/arguments.md) | Add typed arguments, defaults, choices, suggestions, and quotes |
| [Results](./commands/results.md) | Check status, format messages, and return extra data |
| [Command Discovery](./integration/discovery.md) | Load command scripts from folders and export them safely |
| [Sharing Commanders](./integration/sharing.md) | Share one commander across scenes by ID without an autoload |
| [Autocomplete](./integration/autocomplete.md) | Show fuzzy-matched suggestions and replace text at the caret |
| [Command History](./integration/history.md) | Cycle through previous commands with Up and Down |
| [Chat Example](./examples/chat.md) | Try a chat box that runs slash commands |
| [Console Example](./examples/console.md) | Try a drop-down developer console |
| [Configuration](./advanced/configuration.md) | Customize prefixes, script folders, and Boolean words per commander |
| [Custom Argument Types](./advanced/custom-types.md) | Build your own argument converters for game-specific values |
