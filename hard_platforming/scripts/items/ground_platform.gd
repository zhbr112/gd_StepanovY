extends StaticBody2D
## Платформа переменной ширины. Начало координат узла — центр верхней грани.
## Если appears_on_approach = true, платформа невидима и без коллизии,
## пока игрок не подойдёт на appear_distance (появляющиеся платформы).

@export var width: float = 192.0
@export var appears_on_approach: bool = false
@export var appear_distance: float = 380.0

var _appeared: bool = false
var _player: Node2D = null

@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var tile_template: Sprite2D = $Sprite2D


func _ready() -> void:
	_build_tiles()
	_apply_size()
	if appears_on_approach:
		modulate.a = 0.0
		collision.disabled = true
	else:
		set_physics_process(false)


func _build_tiles() -> void:
	tile_template.visible = false
	var texture: Texture2D = tile_template.texture
	var x := 0.0
	while x < width:
		var tile_w: float = minf(96.0, width - x)
		var tile := Sprite2D.new()
		tile.texture = texture
		tile.region_enabled = true
		tile.region_rect = Rect2(272, 16, tile_w / 2.0, 16)
		tile.centered = false
		tile.scale = Vector2(2, 2)
		tile.position = Vector2(-width / 2.0 + x, 0.0)
		add_child(tile)
		x += tile_w


func _apply_size() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(maxf(width, 8.0), 16.0)
	collision.shape = shape
	collision.position = Vector2(0, 8.0)


func _physics_process(_delta: float) -> void:
	if _appeared:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
	if absf(_player.global_position.x - global_position.x) < appear_distance:
		_appear()


func _appear() -> void:
	_appeared = true
	set_physics_process(false)
	collision.set_deferred("disabled", false)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.35)
