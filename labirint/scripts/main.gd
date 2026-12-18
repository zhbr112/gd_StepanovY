extends Node2D

@onready var game_world: Node = $GameWorld
@onready var levels: Node2D = $Levels
@onready var info_label: Label = $UI/InfoLabel
@onready var win_label: Label = $UI/WinLabel


func _ready() -> void:
	game_world.locations_container = levels
	game_world.location_loaded.connect(_on_location_loaded)
	game_world.status_changed.connect(_update_info)
	game_world.game_won.connect(_on_game_won)
	game_world.start_game()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				game_world.restart_location()
			KEY_ESCAPE:
				get_tree().quit()


func _on_location_loaded(_info: Dictionary) -> void:
	win_label.visible = false
	_update_info()


func _on_game_won(stats: Dictionary) -> void:
	win_label.visible = true
	win_label.text = "R - новый лабиринт"
	_update_info()


func _update_info() -> void:
	var level: MazeLevel = game_world.current_level
	if level == null or level.maze_info.is_empty():
		info_label.text = ""
		return
	var info: Dictionary = level.maze_info
	info_label.text = "Сид %d" % [int(info.get("seed", 0))]
