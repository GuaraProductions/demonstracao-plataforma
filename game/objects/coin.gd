extends Area2D
## A coin: when the player enters it, it adds a point, plays its sound and disappears.

const ANIM_SPIN := &"girar"

@onready var _sprite: Sprite2D = %Sprite2D
@onready var _sound: AudioStreamPlayer2D = %AudioStreamPlayer2D
@onready var _animation: AnimationPlayer = %AnimationPlayer


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_animation.play(ANIM_SPIN)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(Player.GROUP):
		(body as Player).add_coin()
		_sprite.hide()
		set_deferred("monitoring", false)
		_sound.play()
		await _sound.finished
		queue_free()
