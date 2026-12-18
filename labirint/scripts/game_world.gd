extends Node

signal location_loaded(info: Dictionary)
signal status_changed
signal game_won(stats: Dictionary)

const LOCATIONS := {
	"maze": "res://scenes/levels/maze_level.tscn",
}
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

@export var locations_container: Node2D
@export var default_location: String = "maze"
@export var maze_width_cells: int = 15
@export var maze_height_cells: int = 11

var current_location_id: String = ""
var current_level: MazeLevel = null
var player: CharacterBody2D = null


func start_game() -> void:
	PlayerData.reset()
	PlayerData.current_seed = randi()
	load_location(default_location)


func load_location(location_id: String, seed_value: int = 0) -> void:
	_save_current_state()
	_unload_current()

	if not LOCATIONS.has(location_id):
		push_error("GameWorld: неизвестная локация «%s»" % location_id)
		return

	var scene: PackedScene = load(LOCATIONS[location_id])
	var level: MazeLevel = scene.instantiate()
	level.width_cells = maze_width_cells
	level.height_cells = maze_height_cells
	if seed_value == 0:
		seed_value = PlayerData.current_seed
	if seed_value == 0:
		seed_value = randi()
	PlayerData.current_seed = seed_value
	level.seed_value = seed_value

	locations_container.add_child(level)
	current_level = level
	current_location_id = location_id
	level.goal_reached.connect(_on_goal_reached)

	_spawn_player()
	_restore_level_state()

	location_loaded.emit(level.maze_info)


func restart_location(new_seed: int = 0) -> void:
	var location_id: String = current_location_id
	_unload_current()
	if new_seed == 0:
		new_seed = randi()
	PlayerData.current_seed = new_seed
	PlayerData.set_flag("chest_opened", false)
	PlayerData.level_states.erase(location_id)
	load_location(location_id, new_seed)


func _unload_current() -> void:
	if current_level != null and is_instance_valid(current_level):
		if current_level.get_parent() != null:
			current_level.get_parent().remove_child(current_level)
		current_level.queue_free()
	current_level = null
	player = null
	current_location_id = ""


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	current_level.add_child(player)
	player.teleport(current_level.get_spawn_position())
	player.cell_entered.connect(_on_player_cell_entered)

	var map_px: Vector2 = Vector2(
		current_level.generator.grid_width,
		current_level.generator.grid_height
	) * MazeLevel.TILE_SIZE
	var cam: Camera2D = player.camera
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(map_px.x)
	cam.limit_bottom = int(map_px.y)
	cam.reset_smoothing()


func _restore_level_state() -> void:
	var state: Dictionary = PlayerData.get_level_state(current_location_id)
	if state.is_empty():
		return
	if int(state.get("seed", 0)) != current_level.generator.seed_used:
		return
	if state.has("player_position"):
		player.teleport(state["player_position"])
		player.camera.reset_smoothing()
	current_level.apply_state(state)
	if bool(state.get("chest_opened", false)):
		PlayerData.set_flag("chest_opened", true)


func _save_current_state() -> void:
	if current_level == null or not is_instance_valid(current_level):
		return
	var state: Dictionary = current_level.export_state()
	if player != null and is_instance_valid(player):
		state["player_position"] = player.position
	PlayerData.save_level_state(current_location_id, state)


func _on_player_cell_entered(_cell: Vector2i) -> void:
	status_changed.emit()


func _on_goal_reached() -> void:
	PlayerData.set_flag("chest_opened", true)
	_save_current_state()

	var stats: Dictionary = current_level.maze_info.duplicate()
	game_won.emit(stats)
