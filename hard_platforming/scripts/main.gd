extends Node
## Точка входа: контейнер уровня + HUD. Меню нет — сразу запускается
## бесконечный уровень; при проигрыше HUD показывает экран «Игра окончена».

@onready var level_container: Node2D = $LevelContainer
@onready var hud: Control = $UI/HUD

var is_game_over: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	GameManager.set_container(level_container)
	GameManager.level_started.connect(_on_level_started)
	hud.retry_requested.connect(_on_retry_pressed)
	GameManager.load_level(0)


func _on_level_started(_index: int, level: Node) -> void:
	is_game_over = false
	hud.hide_game_over()
	if level is LevelBase:
		level.health_changed.connect(hud.set_health)
		level.score_changed.connect(hud.set_score)
		level.info_changed.connect(hud.set_info)
		level.game_over.connect(_on_game_over)
		hud.set_hint(level.get_hint_text())
		level.sync_ui()


func _on_game_over(reason: String) -> void:
	is_game_over = true
	hud.show_game_over(reason)


func _on_retry_pressed() -> void:
	GameManager.restart_level()
