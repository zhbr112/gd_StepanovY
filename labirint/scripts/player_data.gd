extends Node
signal changed

var current_seed: int = 0
var flags: Dictionary = {}
var level_states: Dictionary = {}


func reset() -> void:
	current_seed = 0
	flags.clear()
	level_states.clear()
	changed.emit()

func set_flag(flag_name: String, value: bool = true) -> void:
	flags[flag_name] = value
	changed.emit()


func get_flag(flag_name: String, default_value: bool = false) -> bool:
	return bool(flags.get(flag_name, default_value))


func save_level_state(location_id: String, state: Dictionary) -> void:
	level_states[location_id] = state.duplicate(true)


func get_level_state(location_id: String) -> Dictionary:
	return level_states.get(location_id, {})


func has_level_state(location_id: String) -> bool:
	return level_states.has(location_id)
