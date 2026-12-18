extends LevelBase
## Бесконечный платформер с нарастающей сложностью (задание «Сложный платформинг»).
##
## Возможности:
##  * бесконечная генерация платформ вперёд и удаление пройденных;
##  * падение в пропасть отнимает здоровье и возвращает на последнюю твёрдую опору;
##  * движущиеся платформы (по горизонтали и вертикали);
##  * появляющиеся платформы и собираемые фрукты на них;
##  * фрукт-финиш: при подборе персонаж переносится в начало уровня, круг засчитан;
##  * чем дольше бежишь (время + круги), тем выше сложность: шире пропасти,
##    уже платформы, быстрее и амплитуднее движущиеся платформы, выше перепады высот.

const GROUND_Y := 560.0
const SPAWN_POSITION := Vector2(120.0, 470.0)
const START_X := 280.0
const GENERATE_AHEAD := 1500.0
const DESPAWN_BEHIND := 800.0
const FALL_Y := 780.0
const FINISH_FIRST_X := 1100.0
const FINISH_DISTANCE := 1500.0
const MAX_DIFFICULTY := 6.0
const DIFFICULTY_TIME := 18.0
const DIFFICULTY_PER_LAP := 0.75

const MELON_TEXTURE := preload("res://assets/items/Melon.png")
const KIWI_TEXTURE := preload("res://assets/items/kiwi.png")

@onready var world: Node2D = $Generated
@onready var player_node: CharacterBody2D = $Player

const PLATFORM_SCENE := preload("res://scenes/items/ground_platform.tscn")
const MOVING_PLATFORM_SCENE := preload("res://scenes/items/moving_platform.tscn")
const FRUIT_SCENE := preload("res://scenes/items/fruit.tscn")

var laps: int = 0
var run_time: float = 0.0
var difficulty: float = 1.0
var gen_x: float = START_X
var next_finish_x: float = SPAWN_POSITION.x + FINISH_FIRST_X
var last_floor_node: Node2D = null
var last_floor_offset: Vector2 = Vector2.ZERO
var _ui_timer: float = 0.0
var _segment_index: int = 0
var _reset_pending: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	player = player_node
	player.set_spawn_point(SPAWN_POSITION)
	player.teleport(SPAWN_POSITION)
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	player.camera.limit_left = 0
	player.camera.limit_top = -200
	player.camera.limit_bottom = 780
	_generate_until(SPAWN_POSITION.x + GENERATE_AHEAD)


func get_hint_text() -> String:
	return "A/D — бежать, W — прыжок (двойной). Собирай фрукты-финиши!"


func get_info_text() -> String:
	return "Сложность: x%.1f   Круги: %d   Время: %d с" % [difficulty, laps, int(run_time)]


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or player.health <= 0:
		return
	if _reset_pending:
		# Пересборка уровня на следующем физическом кадре после телепорта:
		# к этому моменту физический мир уже знает новую позицию игрока.
		_reset_pending = false
		_reset_world()
		_emit_info()
		return
	run_time += delta
	_update_difficulty()
	if player.global_position.y > FALL_Y:
		_on_player_fell()
	elif player.is_on_floor():
		_remember_safe_floor()
	_generate_until(player.global_position.x + GENERATE_AHEAD)
	_cleanup_behind(player.global_position.x - DESPAWN_BEHIND)
	_ui_timer -= delta
	if _ui_timer <= 0.0:
		_ui_timer = 0.1
		_emit_info()


func _update_difficulty() -> void:
	difficulty = minf(MAX_DIFFICULTY, 1.0 + run_time / DIFFICULTY_TIME + laps * DIFFICULTY_PER_LAP)


func _difficulty_t() -> float:
	return clampf((difficulty - 1.0) / (MAX_DIFFICULTY - 1.0), 0.0, 1.0)


func _emit_info() -> void:
	info_changed.emit(get_info_text())


func _remember_safe_floor() -> void:
	var collision: KinematicCollision2D = player.get_last_slide_collision()
	if collision == null:
		return
	if collision.get_normal().y > -0.5:
		return
	var collider: Object = collision.get_collider()
	if collider is Node2D:
		last_floor_node = collider
		last_floor_offset = player.global_position - collider.global_position


func _on_player_fell() -> void:
	if player.health <= 0:
		return
	var target := SPAWN_POSITION
	if last_floor_node != null and is_instance_valid(last_floor_node):
		target = last_floor_node.global_position + last_floor_offset
	player.teleport(target)
	player.take_damage(1)


func _on_player_health_changed(current: int, maximum: int) -> void:
	health_changed.emit(current, maximum)


func _on_player_died() -> void:
	game_over.emit("Здоровье закончилось — падений было слишком много")


func _reset_world() -> void:
	for child in world.get_children():
		child.queue_free()
	last_floor_node = null
	gen_x = START_X
	_segment_index = 0
	next_finish_x = SPAWN_POSITION.x + FINISH_FIRST_X
	_generate_until(SPAWN_POSITION.x + 1200.0)


func _cleanup_behind(min_x: float) -> void:
	for child in world.get_children():
		if child is Node2D and child.position.x < min_x:
			child.queue_free()


func _generate_until(limit_x: float) -> void:
	while gen_x < limit_x:
		var t := _difficulty_t()
		var first_segment: bool = gen_x <= START_X + 0.1
		if not first_segment:
			_segment_index += 1
		var gap_max := lerpf(80.0, 190.0, t)
		var gap: float = 0.0 if first_segment else _rng.randf_range(40.0, gap_max)
		gen_x += gap
		var min_width := lerpf(150.0, 80.0, t)
		var width := _rng.randf_range(min_width, min_width + 90.0)
		var is_finish_spot: bool = gen_x + width >= next_finish_x
		if is_finish_spot:
			width = maxf(width, 170.0)
		var y := GROUND_Y
		if not first_segment and _rng.randf() < lerpf(0.0, 0.35, t):
			y = GROUND_Y - _rng.randf_range(45.0, 90.0)
		var force_appear: bool = not first_segment and _segment_index % 3 == 0
		if is_finish_spot:
			_spawn_ground(gen_x + width * 0.5, y, width, force_appear)
			_spawn_finish_fruit(gen_x + width * 0.5, y - 66.0)
			next_finish_x = gen_x + width + FINISH_DISTANCE
		elif not first_segment and not force_appear and _rng.randf() < lerpf(0.15, 0.5, t):
			_spawn_moving(gen_x + width * 0.5, y, width, t)
		else:
			var appears: bool = force_appear or (not first_segment and _rng.randf() < lerpf(0.05, 0.25, t))
			_spawn_ground(gen_x + width * 0.5, y, width, appears)
		if not is_finish_spot and not first_segment and _rng.randf() < 0.28:
			var bonus_x := gen_x + width * 0.5
			_spawn_ground(bonus_x, y - 150.0, 96.0, true)
			_spawn_collectible(bonus_x, y - 150.0 - 52.0)
		gen_x += width


func _spawn_ground(x: float, y: float, width: float, appears: bool) -> void:
	var platform := PLATFORM_SCENE.instantiate()
	platform.width = width
	platform.appears_on_approach = appears
	platform.position = Vector2(x, y)
	world.add_child(platform)


func _spawn_moving(x: float, y: float, width: float, t: float) -> void:
	var platform := MOVING_PLATFORM_SCENE.instantiate()
	platform.width = width
	platform.horizontal = _rng.randf() < 0.7
	platform.phase = _rng.randf() * TAU
	platform.speed = _rng.randf_range(0.9, 1.4 + 1.8 * t)
	if platform.horizontal:
		platform.amplitude = _rng.randf_range(35.0, 55.0 + 85.0 * t)
		platform.position = Vector2(x, y)
	else:
		platform.amplitude = _rng.randf_range(30.0, 45.0 + 45.0 * t)
		platform.position = Vector2(x, y - platform.amplitude)
	world.add_child(platform)


func _spawn_finish_fruit(x: float, y: float) -> void:
	var fruit := FRUIT_SCENE.instantiate()
	fruit.is_finish = true
	fruit.sheet = MELON_TEXTURE
	fruit.position = Vector2(x, y)
	fruit.collected.connect(_on_finish_collected)
	world.add_child(fruit)


func _spawn_collectible(x: float, y: float) -> void:
	var fruit := FRUIT_SCENE.instantiate()
	fruit.is_finish = false
	fruit.sheet = KIWI_TEXTURE
	fruit.position = Vector2(x, y)
	fruit.collected.connect(_on_collectible_collected)
	world.add_child(fruit)


func _on_collectible_collected(_fruit: Node) -> void:
	add_score(10)


func _on_finish_collected(_fruit: Node) -> void:
	# Защита от повторного срабатывания, пока идёт пересборка уровня.
	if _reset_pending:
		return
	_reset_pending = true
	laps += 1
	add_score(100)
	player.teleport(SPAWN_POSITION)
	_update_difficulty()
	_emit_info()
