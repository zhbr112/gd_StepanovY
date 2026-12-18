extends AnimatableBody2D
## Движущаяся платформа: колеблется по горизонтали или вертикали
## (синусоида) от исходной позиции на amplitude со скоростью speed.
## CharacterBody2D-игрок автоматически переносится вместе с ней.

@export var width: float = 128.0
@export var amplitude: float = 64.0
@export var speed: float = 1.2
@export var horizontal: bool = true
@export var phase: float = 0.0

var _origin: Vector2 = Vector2.ZERO
var _time: float = 0.0

@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var tile_template: Sprite2D = $Sprite2D


func _ready() -> void:
	sync_to_physics = true
	_origin = position
	_build_tiles()
	_apply_size()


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


func _physics_process(delta: float) -> void:
	_time += delta
	var offset: float = sin((_time + phase) * speed) * amplitude
	if horizontal:
		position = _origin + Vector2(offset, 0.0)
	else:
		position = _origin + Vector2(0.0, offset)
