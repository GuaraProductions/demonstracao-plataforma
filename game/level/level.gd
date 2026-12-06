extends Node2D
## The level: connects the player to the HUD and puts the player back at the spawn point.

const COIN_FORMAT := "Moedas: %d"

## Demo for the video: also shows a score label inside the world, which the camera leaves behind.
@export var score_in_world: bool = false

@onready var _player: Player = %Personagem
@onready var _hud: Hud = %HUD
@onready var _spawn: Marker2D = %Nascimento
@onready var _world_score: Label = %PlacarNoMundo


func _ready() -> void:
	_player.coins_changed.connect(_on_personagem_coins_changed)
	_player.health_changed.connect(_on_personagem_health_changed)
	_player.died.connect(_on_personagem_died)
	_world_score.visible = score_in_world
	_player.global_position = _spawn.global_position
	_hud.set_health(_player.max_health, _player.max_health)


func _on_personagem_coins_changed(total: int) -> void:
	_hud.set_coins(total)
	_world_score.text = COIN_FORMAT % total


func _on_personagem_health_changed(current: int, maximum: int) -> void:
	_hud.set_health(current, maximum)


func _on_personagem_died() -> void:
	_player.respawn(_spawn.global_position)
