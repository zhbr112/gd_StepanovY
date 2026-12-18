extends LevelBase
## Тренировочный уровень шаблона: статичные платформы, слизь, собираемые фрукты.
## Показывает связь уровня с HUD через сигналы LevelBase.

@onready var player_node: CharacterBody2D = $Player


func _ready() -> void:
	player = player_node
	player.set_camera_enabled(false)
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	for child in $Collectibles.get_children():
		if child.has_signal("collected"):
			child.collected.connect(_on_collectible_collected)


func _on_player_health_changed(current: int, maximum: int) -> void:
	health_changed.emit(current, maximum)


func _on_player_died() -> void:
	game_over.emit("Здоровье закончилось")


func _on_collectible_collected(_fruit: Node) -> void:
	add_score(10)
