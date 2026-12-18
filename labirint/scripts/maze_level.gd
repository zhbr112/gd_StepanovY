class_name MazeLevel
extends Node2D

signal goal_reached
signal built(info: Dictionary)

const TILE_SIZE := 16
const WALL_TERRAIN_SET := 0
const WALL_TERRAIN := 0
const FLOOR_TILES: Array[Vector2i] = [
	Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5),
	Vector2i(0, 6), Vector2i(1, 6), Vector2i(2, 6),
]
const CHEST_TEXTURE := preload("res://assets/objects/chest.png")
const CHEST_FRAME := Rect2(16, 12, 16, 20)

@export var width_cells: int = 15
@export var height_cells: int = 11
@export var seed_value: int = 0

@onready var floor_layer: TileMapLayer = $Floor
@onready var walls_layer: TileMapLayer = $Walls
@onready var entities: Node2D = $Entities

var generator: MazeGenerator
var maze_info: Dictionary = {}
var chest_opened: bool = false
var _chest: Area2D


func _ready() -> void:
	build(seed_value)


func build(p_seed: int) -> void:
	seed_value = p_seed if p_seed != 0 else randi()

	generator = MazeGenerator.new()
	generator.generate(width_cells, height_cells, seed_value)
	maze_info = generator.stats.duplicate()

	floor_layer.clear()
	for gy in generator.grid_height:
		for gx in generator.grid_width:
			var tile: Vector2i = FLOOR_TILES[(gx * 7 + gy * 13) % FLOOR_TILES.size()]
			floor_layer.set_cell(Vector2i(gx, gy), 0, tile)

	walls_layer.clear()
	var wall_cells: Array[Vector2i] = []
	for gy in generator.grid_height:
		for gx in generator.grid_width:
			if not generator.is_floor(gx, gy):
				wall_cells.append(Vector2i(gx, gy))
	walls_layer.set_cells_terrain_connect(wall_cells, WALL_TERRAIN_SET, WALL_TERRAIN, true)

	_spawn_chest()

	built.emit(maze_info)


func cell_to_world(cell: Vector2i) -> Vector2:
	var tile: Vector2i = generator.cell_to_tile(cell)
	return tile_to_world(tile)


func tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(tile.x * TILE_SIZE + TILE_SIZE / 2.0, tile.y * TILE_SIZE + TILE_SIZE / 2.0)


func get_spawn_position() -> Vector2:
	return cell_to_world(generator.start_cell)


func get_goal_position() -> Vector2:
	return cell_to_world(generator.finish_cell)


func export_state() -> Dictionary:
	return {
		"seed": generator.seed_used,
		"width_cells": width_cells,
		"height_cells": height_cells,
		"chest_opened": chest_opened,
	}


func apply_state(state: Dictionary) -> void:
	if bool(state.get("chest_opened", false)):
		chest_opened = true
		if _chest != null:
			_chest.queue_free()
			_chest = null


func _spawn_chest() -> void:
	if _chest != null and is_instance_valid(_chest):
		_chest.queue_free()
	_chest = null
	chest_opened = false

	_chest = Area2D.new()
	_chest.name = "Chest"
	_chest.position = get_goal_position()
	_chest.monitoring = true
	_chest.collision_layer = 0
	_chest.collision_mask = 1

	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture = CHEST_TEXTURE
	sprite.region_enabled = true
	sprite.region_rect = CHEST_FRAME
	_chest.add_child(sprite)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 12)
	shape.shape = rect
	_chest.add_child(shape)

	_chest.body_entered.connect(_on_chest_body_entered)
	entities.add_child(_chest)


func _on_chest_body_entered(body: Node) -> void:
	if chest_opened:
		return
	if not body is CharacterBody2D:
		return
	chest_opened = true
	goal_reached.emit()
