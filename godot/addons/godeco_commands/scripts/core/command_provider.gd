@abstract
class_name GodecoCommandProvider
extends RefCounted

## Base class for command scripts discovered in configured folders.

## Creates commands for the commander that is discovering this provider.
@abstract func get_commands(commander: GodecoCommander) -> Array[GodecoCommand]
