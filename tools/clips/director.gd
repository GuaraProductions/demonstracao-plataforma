extends Node
## Records the gameplay clips of the video with Godot's Movie Maker.
## Each clip sets up the level, then presses input actions on a timeline and quits.
## Run one clip (see tools/clips/record.py):
##   godot --path . --write-movie out.avi --fixed-fps 30 res://tools/clips/director.tscn -- --clip=<name>

const LEVEL_SCENE := preload("res://game/level/level.tscn")
const TILE := 64.0
const GROUND_Y := 14 * TILE

const LEFT := &"move_left"
const RIGHT := &"move_right"
const JUMP := &"jump"
const SHOOT := &"shoot"

## Every clip: duration (s), setup (called before the level enters the tree)
## and timeline steps [time, op, action]. op is "press", "release", "tap" or "pause" (opens the pause menu).
var _clips: Dictionary = {
	"corre-pula-moeda": {
		"duration": 3.8, "player_x": 224.0,
		"steps": [[0.2, "press", RIGHT], [1.4, "tap", JUMP], [2.5, "release", RIGHT]],
	},
	"espinhos": {
		"duration": 3.4, "player_x": 640.0,
		"steps": [[0.2, "press", RIGHT], [0.75, "tap", JUMP], [2.2, "release", RIGHT]],
	},
	"caixa-cai": {
		"duration": 3.5, "player_x": 900.0, "camera": Vector2(1312, 700), "zoom": 1.3,
		"crate": {"position": Vector2(1290, 300), "rotation": 0.5, "spin": 2.5},
		"steps": [],
	},
	"caixa-briga": {
		"duration": 4.0, "player_x": 900.0, "camera": Vector2(1312, 820), "zoom": 2.0,
		"crate": {"position": Vector2(1312, GROUND_Y - 32), "fight": true},
		"steps": [],
	},
	"camera-sem-suavizacao": {
		"duration": 3.6, "player_x": 2500.0, "smoothing": false,
		"steps": [[0.3, "press", RIGHT], [2.0, "release", RIGHT]],
	},
	"camera-com-suavizacao": {
		"duration": 3.6, "player_x": 2500.0, "smoothing": true,
		"steps": [[0.3, "press", RIGHT], [2.0, "release", RIGHT]],
	},
	"camera-sem-limite": {
		"duration": 3.0, "player_x": 900.0, "limits": false,
		"steps": [[0.2, "press", LEFT], [2.2, "release", LEFT]],
	},
	"camera-com-limite": {
		"duration": 3.0, "player_x": 900.0, "limits": true,
		"steps": [[0.2, "press", LEFT], [2.2, "release", LEFT]],
	},
	"parallax": {
		"duration": 5.5, "player_x": 2460.0,
		"steps": [[0.3, "press", RIGHT], [3.8, "release", RIGHT]],
	},
	"placar-no-mundo": {
		"duration": 4.0, "player_x": 2460.0, "world_score": Vector2(1820, 700), "hud": false,
		"steps": [[0.3, "press", RIGHT], [3.3, "release", RIGHT]],
	},
	"placar-no-hud": {
		"duration": 4.0, "player_x": 2460.0, "score_in_hud": true,
		"steps": [[0.3, "press", RIGHT], [3.3, "release", RIGHT]],
	},
	"inimigo-raio": {
		"duration": 6.0, "player_x": 900.0, "camera": Vector2(1680, 620), "zoom": 2.2,
		"enemy": Vector2(1800, 10 * TILE),
		"steps": [],
	},
	"so-corre": {
		"duration": 3.4, "player_x": 2460.0, "player_zoom": 1.6,
		"steps": [[0.2, "press", RIGHT], [3.4, "release", RIGHT]],
	},
	"so-pula": {
		"duration": 3.4, "player_x": 3500.0, "camera": Vector2(3400, 640), "zoom": 1.4,
		"steps": [[0.3, "tap", JUMP], [1.4, "tap", JUMP], [2.5, "tap", JUMP]],
	},
	"fase-inteira": {
		"duration": 11.5, "player_x": 1600.0,
		"steps": [[0.2, "press", RIGHT], [1.82, "tap", JUMP], [3.12, "tap", JUMP],
			[4.62, "tap", JUMP], [5.6, "release", RIGHT], [5.9, "pause", &""]],
	},
	"bala": {
		"duration": 3.0, "player_x": 2560.0, "enemy": Vector2(3250, GROUND_Y),
		"steps": [[0.3, "tap", JUMP], [0.75, "tap", SHOOT]],
	},
}

var _clip: Dictionary
var _time := 0.0
var _next_step := 0
var _release_at: Dictionary = {}


func _ready() -> void:
	var name := _clip_name()
	if not _clips.has(name):
		push_error("Unknown clip '%s'. Clips: %s" % [name, ", ".join(_clips.keys())])
		get_tree().quit(1)
		return
	_clip = _clips[name]
	# The director keeps its timeline while the game is paused; the level pauses as usual.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var level := LEVEL_SCENE.instantiate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	_setup(level)
	add_child(level)
	_after_ready(level)


func _physics_process(delta: float) -> void:
	_time += delta
	for action: StringName in _release_at.keys():
		if _time >= _release_at[action]:
			Input.action_release(action)
			_release_at.erase(action)
	var steps: Array = _clip.get("steps", [])
	while _next_step < steps.size() and _time >= steps[_next_step][0]:
		var step: Array = steps[_next_step]
		match step[1]:
			"press":
				Input.action_press(step[2])
			"release":
				Input.action_release(step[2])
			"pause":
				var event := InputEventAction.new()
				event.action = &"pause"
				event.pressed = true
				Input.parse_input_event(event)
			"tap":
				Input.action_press(step[2])
				_release_at[step[2]] = _time + 0.1
		_next_step += 1
	if _time >= _clip.duration:
		get_tree().quit()


func _clip_name() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--clip="):
			return arg.trim_prefix("--clip=")
	return ""


## Changes made before _ready of the level nodes.
func _setup(level: Node) -> void:
	var spawn: Marker2D = level.get_node("Nascimento")
	spawn.position.x = _clip.get("player_x", spawn.position.x)
	if _clip.has("world_score"):
		level.set("score_in_world", true)
		(level.get_node("PlacarNoMundo") as Label).position = _clip.world_score
	if _clip.has("crate"):
		var crate: RigidBody2D = level.get_node("Caixa")
		var c: Dictionary = _clip.crate
		crate.position = c.position
		crate.rotation = c.get("rotation", 0.0)
		crate.angular_velocity = c.get("spin", 0.0)
		crate.set("fight_physics", c.get("fight", false))
	if _clip.has("enemy"):
		(level.get_node("Inimigo") as Node2D).position = _clip.enemy
	var camera: Camera2D = level.get_node("Personagem/Camera2D")
	if _clip.has("player_zoom"):
		var pz: float = _clip.player_zoom
		camera.zoom = Vector2(pz, pz)
	if _clip.has("smoothing"):
		camera.position_smoothing_enabled = _clip.smoothing
		camera.position_smoothing_speed = 3.0
	if _clip.has("limits") and not _clip.limits:
		camera.limit_left = -10000000
		camera.limit_top = -10000000
		camera.limit_right = 10000000
		camera.limit_bottom = 10000000


## Changes made after the level is ready.
func _after_ready(level: Node) -> void:
	var hud: CanvasLayer = level.get_node("HUD")
	if not _clip.get("hud", true):
		hud.visible = false
	if _clip.get("score_in_hud", false):
		var label: Label = level.get_node("PlacarNoMundo")
		for child in hud.get_children():
			if child is CanvasItem:
				child.visible = false
		label.get_parent().remove_child(label)
		hud.add_child(label)
		label.position = Vector2(48, 40)
		label.visible = true
	if _clip.has("camera"):
		var fixed := Camera2D.new()
		fixed.position = _clip.camera
		var z: float = _clip.get("zoom", 1.0)
		fixed.zoom = Vector2(z, z)
		add_child(fixed)
		fixed.make_current()
