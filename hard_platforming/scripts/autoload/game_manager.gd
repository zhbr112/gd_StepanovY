extends Node
## Менеджер уровня (autoload): загружает бесконечный уровень и перезапускает его.
## Main назначает контейнер уровней.

signal level_started(index: int, level: Node)

const LEVELS: Array[Dictionary] = [
	{"title": "Бесконечный уровень", "path": "res://scenes/levels/endless_level.tscn"},
]

var current_level_index: int = 0
var current_level: Node = null
var level_container: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func set_container(container: Node) -> void:
	level_container = container


func load_level(index: int) -> void:
	if level_container == null or LEVELS.is_empty():
		return
	index = clampi(index, 0, LEVELS.size() - 1)
	current_level_index = index
	if current_level != null and is_instance_valid(current_level):
		level_container.remove_child(current_level)
		current_level.queue_free()
		current_level = null
	var scene: PackedScene = load(LEVELS[index]["path"])
	if scene == null:
		return
	current_level = scene.instantiate()
	level_container.add_child(current_level)
	current_level.name = LEVELS[index]["title"]
	level_started.emit(index, current_level)


func restart_level() -> void:
	load_level(current_level_index)
