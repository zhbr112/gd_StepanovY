extends Area2D
## Фрукт: собираемый предмет или фрукт-финиш (is_finish = true).
## Кадры спрайта проигрываются по кругу. При касании игроком испускает сигнал collected.

signal collected(fruit: Node)

@export var is_finish: bool = false
@export var sheet: Texture2D = preload("res://assets/items/cherries.png")

var _time: float = 0.0
var _collected: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var sparkles: GPUParticles2D = $Sparkles

func _ready() -> void:
	sprite.texture = sheet
	sprite.hframes = 17
	body_entered.connect(_on_body_entered)
	sparkles.visible = is_finish
	sparkles.emitting = is_finish
	if is_finish:
		scale = Vector2(2.2, 2.2)
		var label := Label.new()
		label.text = "ФИНИШ"
		label.add_theme_font_size_override("font_size", 11)
		label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.6))
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		label.add_theme_constant_override("outline_size", 5)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(-46, -38)
		label.size = Vector2(92, 16)
		add_child(label)


func _process(delta: float) -> void:
	_time += delta
	sprite.frame = int(_time * 12.0) % sprite.hframes
	sprite.position.y = sin(_time * 3.0) * 4.0


func _on_body_entered(body: Node) -> void:
	if _collected:
		return
	# После телепорта игрока физический мир может один кадр прислать устаревшее
	# перекрытие — отбрасываем события, где тело далеко от фрукта по координатам.
	if body is Node2D and body.global_position.distance_to(global_position) > 110.0:
		return
	if body is CharacterBody2D:
		_collected = true
		set_deferred("monitoring", false)
		collected.emit(self)
		if not is_finish:
			var tween := create_tween()
			tween.tween_property(self, "scale", Vector2.ZERO, 0.12)
			tween.tween_callback(queue_free)
