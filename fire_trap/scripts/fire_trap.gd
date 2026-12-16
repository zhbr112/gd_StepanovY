extends StaticBody2D
## Огненная ловушка: загорается, когда игрок наступает на неё, горит burn_time
## секунд, затем прогорает и остывает. Пока горит — откидывает игрока от себя.

signal ignited
signal extinguished

enum State { OFF, BURNING, COOLDOWN }

## Сколько секунд горит огонь.
@export var burn_time := 2.5
## Сколько секунд ловушка остывает после прогорания (не срабатывает).
@export var cooldown_time := 1.5
## Длина анимации "out" — должна совпадать с длиной в AnimationPlayer.
@export var out_animation_time := 0.42

var state: State = State.OFF

@onready var sprite: Sprite2D = $Sprite2D
@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var area: Area2D = $TriggerArea
@onready var sparks: GPUParticles2D = $Sparks


func _ready() -> void:
	animation.play("idle")
	area.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	# Реагируем только на игрока (у него есть метод knockback),
	# слизь и камни игнорируем.
	if not (body is CharacterBody2D) or not body.has_method("knockback"):
		return
	if state == State.OFF:
		_ignite()
	if state == State.BURNING:
		body.knockback(global_position)


## Зажечь ловушку и через burn_time погасить.
func _ignite() -> void:
	state = State.BURNING
	animation.play("burn")
	sparks.emitting = true
	ignited.emit()
	await get_tree().create_timer(burn_time).timeout
	if not is_inside_tree():
		return
	_extinguish()


## Погасить огонь: короткая анимация прогорания, искры и звук выключаются.
func _extinguish() -> void:
	state = State.COOLDOWN
	sparks.emitting = false
	animation.play("out")
	extinguished.emit()
	await get_tree().create_timer(out_animation_time).timeout
	if not is_inside_tree():
		return
	animation.play("idle")
	await get_tree().create_timer(cooldown_time).timeout
	if state == State.COOLDOWN:
		state = State.OFF
