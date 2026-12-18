extends CharacterBody2D
## Игрок: конечный автомат состояний (IDLE / RUN / JUMP / DOUBLE_JUMP / STUN),
## здоровье, неуязвимость после урона, телепорт и камера.

signal health_changed(current: int, maximum: int)
signal damaged(amount: int)
signal died

enum State { IDLE, RUN, JUMP, DOUBLE_JUMP, STUN }

@export var max_health: int = 3
@export var speed: float = 220.0
@export var jump_velocity: float = -430.0
@export var gravity: float = 900.0

const STUN_TIME := 0.4
const INVULNERABLE_TIME := 1.0

var health: int = 3
var bounce_delay: float = 0.0
var double_jump: bool = true
var invulnerable_time: float = 0.0
var controls_enabled: bool = true
var current_state: State = State.IDLE
var spawn_point: Vector2 = Vector2.ZERO
var _flash_tween: Tween = null

@onready var animation: AnimationPlayer = $Sprite2D/AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	spawn_point = global_position
	health = max_health
	set_state(State.IDLE)


func set_spawn_point(point: Vector2) -> void:
	spawn_point = point


func teleport(point: Vector2) -> void:
	global_position = point
	velocity = Vector2.ZERO
	double_jump = true
	bounce_delay = 0.0
	if camera != null:
		camera.reset_smoothing()
	set_state(State.IDLE)


func set_camera_enabled(value: bool) -> void:
	camera.enabled = value


func take_damage(amount: int = 1) -> void:
	if amount <= 0 or health <= 0 or invulnerable_time > 0.0:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	damaged.emit(amount)
	if health <= 0:
		controls_enabled = false
		velocity = Vector2.ZERO
		animation.play("idle")
		died.emit()
		return
	invulnerable_time = INVULNERABLE_TIME
	_flash()


func heal_full() -> void:
	health = max_health
	health_changed.emit(health, max_health)


func _flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	modulate = Color(1.0, 0.45, 0.45, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, "modulate", Color.WHITE, INVULNERABLE_TIME)


func set_state(new_state: State) -> void:
	current_state = new_state


func _current_speed() -> float:
	return speed


func handle_idle(delta: float) -> void:
	animation.play("idle")
	var direction := Input.get_axis("left", "right")
	if direction != 0.0:
		velocity.x = direction * _current_speed()
		set_state(State.RUN)
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed / 40.0)
	if Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
		double_jump = true
		set_state(State.JUMP)


func handle_run(delta: float) -> void:
	animation.play("run")
	var direction := Input.get_axis("left", "right")
	if direction != 0.0:
		velocity.x = direction * _current_speed()
	else:
		set_state(State.IDLE)
		return
	if Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
		double_jump = true
		set_state(State.JUMP)


func handle_jump(delta: float) -> void:
	animation.play("jump")
	if Input.is_action_just_pressed("jump") and double_jump:
		velocity.y = jump_velocity
		double_jump = false
		set_state(State.DOUBLE_JUMP)
	var direction := Input.get_axis("left", "right")
	velocity.x = lerpf(velocity.x, direction * _current_speed(), 0.2)


func handle_double_jump(delta: float) -> void:
	animation.play("double_jump")
	if velocity.y > 0.0:
		set_state(State.JUMP)
	var direction := Input.get_axis("left", "right")
	velocity.x = lerpf(velocity.x, direction * _current_speed(), 0.2)


func handle_stun(delta: float) -> void:
	if bounce_delay <= 0.0:
		set_state(State.IDLE)
	bounce_delay -= delta


func update_flip() -> void:
	sprite.flip_h = velocity.x < 0.0


func handle_collisions(delta: float) -> void:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()
		if collider == null:
			continue
		if not (collider is Node):
			continue
		var collider_name: String = collider.name
		if "Wall" in collider_name:
			var normal := collision.get_normal()
			if absf(normal.x) > 0.8:
				velocity = normal * speed
				bounce_delay = STUN_TIME
				set_state(State.STUN)
		if "JumpBox" in collider_name:
			var normal := collision.get_normal()
			if normal.y < -0.8:
				velocity.y = normal.y * speed * 2.0
				set_state(State.JUMP)
		if "Slime" in collider_name:
			var normal := collision.get_normal()
			if normal.y < -0.8 and collider.has_method("crush") and not collider.is_crushed:
				collider.crush()
				velocity.y = normal.y * collider.STOMP_BOUNCE
				double_jump = true
				set_state(State.JUMP)


func _physics_process(delta: float) -> void:
	if invulnerable_time > 0.0:
		invulnerable_time = maxf(invulnerable_time - delta, 0.0)
	if not controls_enabled:
		if not is_on_floor():
			velocity.y += gravity * delta
		velocity.x = move_toward(velocity.x, 0.0, speed)
		move_and_slide()
		return

	match current_state:
		State.IDLE:
			handle_idle(delta)
		State.RUN:
			handle_run(delta)
		State.JUMP:
			handle_jump(delta)
		State.DOUBLE_JUMP:
			handle_double_jump(delta)
		State.STUN:
			handle_stun(delta)

	if not is_on_floor():
		velocity.y += gravity * delta

	handle_collisions(delta)
	update_flip()
	move_and_slide()

	if is_on_floor() and current_state in [State.JUMP, State.DOUBLE_JUMP]:
		if absf(velocity.x) > 1.0:
			set_state(State.RUN)
		else:
			set_state(State.IDLE)
