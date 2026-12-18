class_name LevelBase
extends Node2D
## Базовый класс уровня. Уровень сам содержит игрока, музыку и сообщает
## Main (и через него HUD) о здоровье, счёте, подсказках и конце игры.

signal health_changed(current: int, maximum: int)
signal score_changed(score: int)
signal info_changed(text: String)
signal game_over(reason: String)

var player: Node = null
var score: int = 0


func get_player() -> Node:
	return player


## Вызывается Main сразу после подключения сигналов, чтобы HUD получил
## начальные значения (уровень к этому моменту уже в _ready).
func sync_ui() -> void:
	if player != null and is_instance_valid(player):
		health_changed.emit(player.health, player.max_health)
	score_changed.emit(score)
	info_changed.emit(get_info_text())


## Подсказка об управлении (нижняя строка HUD).
func get_hint_text() -> String:
	return "A/D — идти, W — прыжок (двойной)"


## Информация уровня в верхней панели HUD (по умолчанию пусто).
func get_info_text() -> String:
	return ""


func add_score(amount: int) -> void:
	score += amount
	score_changed.emit(score)
