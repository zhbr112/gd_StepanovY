extends StaticBody2D
## Слизь-враг. Пока жива — «дышит» squash-stretch анимацией и служит опорой.
## Когда игрок приземляется сверху, вызывается crush(): слизь расплющивается
## в лепёшку, брызгает частицами и перестаёт быть препятствием.

signal crushed

## Скорость, с которой игрок отскакивает от слизи (применяет игрок).
const STOMP_BOUNCE := 340.0
## Пауза перед отключением коллизии, чтобы сплющивание было видно.
const CRUSH_DELAY := 0.12

## Расплющена ли слизь (повторный crush() ничего не делает).
var is_crushed := false

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var particles: GPUParticles2D = $SquashParticles


func _ready() -> void:
	animation.play("idle")


## Расплющить слизь. Вызывается игроком при приземлении на неё сверху.
func crush() -> void:
	if is_crushed:
		return
	is_crushed = true
	animation.play("crush")
	particles.restart()
	particles.emitting = true
	# Даём анимации сплющивания проиграться и только потом убираем опору.
	await get_tree().create_timer(CRUSH_DELAY).timeout
	collision.set_deferred("disabled", true)
	crushed.emit()
