extends Control
## HUD персонажа: здоровье (сердца), счёт, информация об уровне,
## подсказка об управлении и экран «Игра окончена».

signal retry_requested

const HEART_FULL := preload("res://assets/ui/heart_full.png")
const HEART_EMPTY := preload("res://assets/ui/heart_empty.png")

@onready var hearts_box: HBoxContainer = $TopBar/Row/Hearts
@onready var info_label: Label = $TopBar/Row/InfoLabel
@onready var score_label: Label = $TopBar/Row/ScoreLabel
@onready var hint_label: Label = $HintLabel
@onready var game_over_panel: Control = $GameOver
@onready var reason_label: Label = $GameOver/Center/Panel/Margin/VBox/ReasonLabel
@onready var retry_button: Button = $GameOver/Center/Panel/Margin/VBox/RetryButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	retry_button.pressed.connect(func() -> void: retry_requested.emit())
	game_over_panel.visible = false


func set_health(current: int, maximum: int) -> void:
	while hearts_box.get_child_count() > maximum:
		var extra := hearts_box.get_child(hearts_box.get_child_count() - 1)
		hearts_box.remove_child(extra)
		extra.queue_free()
	while hearts_box.get_child_count() < maximum:
		var heart := TextureRect.new()
		heart.custom_minimum_size = Vector2(32, 32)
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hearts_box.add_child(heart)
	for i in hearts_box.get_child_count():
		var heart := hearts_box.get_child(i) as TextureRect
		heart.texture = HEART_FULL if i < current else HEART_EMPTY


func set_score(score: int) -> void:
	score_label.text = "Счёт: %d" % score


func set_info(text: String) -> void:
	info_label.text = text


func set_hint(text: String) -> void:
	hint_label.text = text


func show_game_over(reason: String) -> void:
	reason_label.text = reason
	game_over_panel.visible = true


func hide_game_over() -> void:
	game_over_panel.visible = false
