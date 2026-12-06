extends Area2D
## Spikes: when the player enters them, the player loses health.


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(Player.GROUP):
		(body as Player).take_damage()
