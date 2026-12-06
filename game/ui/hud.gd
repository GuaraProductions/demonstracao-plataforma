class_name Hud
extends CanvasLayer
## The HUD: coin counter, health bar and the pause menu. It stays on the screen, not in the level.

const ACTION_PAUSE := &"pause"
const COIN_FORMAT := "%d"

@onready var _coins: Label = %Moedas
@onready var _health: ProgressBar = %Vida
@onready var _pause_menu: Control = %MenuPausa
@onready var _resume: Button = %Continuar
@onready var _quit: Button = %Sair


func _ready() -> void:
	_pause_menu.hide()
	_resume.pressed.connect(_on_continuar_pressed)
	_quit.pressed.connect(_on_sair_pressed)
	set_coins(0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION_PAUSE):
		_set_paused(not get_tree().paused)


func set_coins(total: int) -> void:
	_coins.text = COIN_FORMAT % total


func set_health(current: int, maximum: int) -> void:
	_health.max_value = maximum
	_health.value = current


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	_pause_menu.visible = paused
	if paused:
		_resume.grab_focus()


func _on_continuar_pressed() -> void:
	_set_paused(false)


func _on_sair_pressed() -> void:
	get_tree().quit()
