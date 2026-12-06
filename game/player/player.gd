class_name Player
extends CharacterBody2D
## The platformer character: runs, jumps, collects coins, shoots and takes damage.

signal coins_changed(total: int)
signal health_changed(current: int, maximum: int)
signal died

const GROUP := &"player"
const ANIM_IDLE := &"parado"
const ANIM_RUN := &"correndo"
const ANIM_JUMP := &"pulando"
const ANIM_BLINK := &"piscar"
const ACTION_LEFT := &"move_left"
const ACTION_RIGHT := &"move_right"
const ACTION_JUMP := &"jump"
const ACTION_SHOOT := &"shoot"

@export_group("Movement")
@export_range(50.0, 1000.0, 10.0) var speed: float = 420.0
@export_range(-1600.0, -100.0, 10.0) var jump_velocity: float = -950.0

@export_group("Combat")
@export var bullet_scene: PackedScene
@export_range(1, 10) var max_health: int = 3

var coins: int = 0
var health: int = 0
var _facing: float = 1.0

@onready var _sprite: AnimatedSprite2D = %AnimatedSprite2D
@onready var _blink: AnimationPlayer = %AnimationPlayer
@onready var _invincibility: Timer = %Invencibilidade
@onready var _muzzle: Marker2D = %Arma


func _ready() -> void:
	add_to_group(GROUP)
	health = max_health
	_invincibility.timeout.connect(_on_invencibilidade_timeout)
	if bullet_scene == null:
		push_warning("Player: bullet_scene is not set; shooting is disabled.")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed(ACTION_JUMP) and is_on_floor():
		velocity.y = jump_velocity
	var direction := Input.get_axis(ACTION_LEFT, ACTION_RIGHT)
	if direction != 0.0:
		velocity.x = direction * speed
		_face(signf(direction))
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
	move_and_slide()
	_update_animation()
	if Input.is_action_just_pressed(ACTION_SHOOT):
		_shoot()


func add_coin() -> void:
	coins += 1
	coins_changed.emit(coins)


func take_damage() -> void:
	if not _invincibility.is_stopped():
		return
	health -= 1
	health_changed.emit(health, max_health)
	if health <= 0:
		died.emit()
		return
	_invincibility.start()
	_blink.play(ANIM_BLINK)


func respawn(at: Vector2) -> void:
	global_position = at
	velocity = Vector2.ZERO
	health = max_health
	health_changed.emit(health, max_health)


func _face(direction: float) -> void:
	_facing = direction
	_sprite.flip_h = direction < 0.0
	_muzzle.position.x = absf(_muzzle.position.x) * direction


func _update_animation() -> void:
	if not is_on_floor():
		_sprite.play(ANIM_JUMP)
	elif absf(velocity.x) > 0.0:
		_sprite.play(ANIM_RUN)
	else:
		_sprite.play(ANIM_IDLE)


func _shoot() -> void:
	if bullet_scene == null:
		return
	var bullet := bullet_scene.instantiate() as Bullet
	bullet.direction = _facing
	get_parent().add_child(bullet)
	bullet.global_position = _muzzle.global_position


func _on_invencibilidade_timeout() -> void:
	_blink.stop()
	_sprite.modulate = Color.WHITE
