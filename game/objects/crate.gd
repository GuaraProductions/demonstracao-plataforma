extends RigidBody2D
## A crate moved by the physics engine.
## With fight_physics on, the script sets the position every frame: the trap the video shows
## (the body shakes and goes through the floor).

@export var fight_physics: bool = false
## How fast the script pushes the crate down when fight_physics is on (px/s).
@export var push_speed: float = 40.0

var _pinned_position: Vector2


func _ready() -> void:
	_pinned_position = position
	set_physics_process(fight_physics)


func _physics_process(delta: float) -> void:
	_pinned_position.y += push_speed * delta
	position = _pinned_position
