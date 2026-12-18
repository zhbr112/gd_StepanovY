extends CharacterBody2D

signal cell_entered(cell: Vector2i)

const SPEED := 90.0
const TILE := 16
const SHEET_COLUMNS := 4

@onready var sprite: Sprite2D = $Sprite2D
@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var camera: Camera2D = $Camera2D

var facing: String = "down"
var _current_anim: String = ""
var _last_cell: Vector2i = Vector2i(-999, -999)


func _ready() -> void:
	_last_cell = current_cell()
	_play_anim("idle_" + facing)


func _physics_process(delta: float) -> void:
	var direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * SPEED
	move_and_slide()
	_update_animation(direction)

	var cell: Vector2i = current_cell()
	if cell != _last_cell:
		_last_cell = cell
		cell_entered.emit(cell)


func teleport(new_position: Vector2) -> void:
	position = new_position
	velocity = Vector2.ZERO
	_last_cell = current_cell()


func current_cell() -> Vector2i:
	return Vector2i((position / float(TILE)).floor())


func current_frame_row() -> int:
	return sprite.frame / SHEET_COLUMNS


func _update_animation(direction: Vector2) -> void:
	if direction.length() < 0.1:
		_play_anim("idle_" + facing)
		return
	if absf(direction.x) > absf(direction.y):
		facing = "right" if direction.x > 0 else "left"
	else:
		facing = "down" if direction.y > 0 else "up"
	_play_anim("walk_" + facing)


func _play_anim(anim_name: String) -> void:
	if _current_anim == anim_name and animation.is_playing():
		return
	_current_anim = anim_name
	animation.play(anim_name)
