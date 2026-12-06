class_name Bullet
extends Area2D
## A shot that flies straight and frees itself when it leaves the screen or hits a wall.

@export_range(100.0, 3000.0, 50.0) var speed: float = 1200.0

var direction: float = 1.0

@onready var _notifier: VisibleOnScreenNotifier2D = %VisibleOnScreenNotifier2D


func _ready() -> void:
	_notifier.screen_exited.connect(_on_visible_on_screen_notifier_2d_screen_exited)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position.x += direction * speed * delta


func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()


func _on_body_entered(_body: Node2D) -> void:
	queue_free()
