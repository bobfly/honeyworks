extends Node
## First scene: opens the title screen (or the level an autotest names).

func _ready() -> void:
	Game.open_start.call_deferred()
