extends CharacterBody2D
## An enemy that walks on a platform and turns back when its ray stops touching the floor.

const ANIM_WALK := &"andando"

@export_range(20.0, 400.0, 10.0) var speed: float = 110.0

var _direction: float = -1.0

@onready var _sprite: AnimatedSprite2D = %AnimatedSprite2D
@onready var _floor_ray: RayCast2D = %RayCast2D


func _ready() -> void:
	_sprite.play(ANIM_WALK)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif not _floor_ray.is_colliding() or is_on_wall():
		_turn()
	velocity.x = _direction * speed
	move_and_slide()


func _turn() -> void:
	_direction = -_direction
	_floor_ray.position.x = -_floor_ray.position.x
	_sprite.flip_h = _direction > 0.0
