extends SceneTree
## Builds the demo game: input map, tileset and all scenes. Run again after changing it:
##   "$GODOT4_BIN" --headless --path . --script res://tools/build_game.gd
## Node names are in Portuguese because they appear on screen in the video.

const KENNEY := "res://assets/kenney/platformer/"
const TILES := KENNEY + "Sprites/Tiles/Default/"
const CHARS := KENNEY + "Sprites/Characters/Default/"
const ENEMIES := KENNEY + "Sprites/Enemies/Default/"
const BGS := KENNEY + "Sprites/Backgrounds/Default/"
const SOUNDS := KENNEY + "Sounds/"
const SHEET := KENNEY + "Spritesheets/spritesheet-tiles-default.png"
const SHEET_XML := KENNEY + "Spritesheets/spritesheet-tiles-default.xml"
const UI := "res://assets/kenney/ui/"
const FONT := UI + "Font/Kenney Future.ttf"

const TILE := 64
const LEVEL_W := 64
const LEVEL_H := 17
const GROUND_ROW := 14
const LEDGE_ROW := 10
const GROUND_Y := GROUND_ROW * TILE

const SOLID: Array[String] = [
	"terrain_grass_block_top", "terrain_grass_block_top_left", "terrain_grass_block_top_right",
	"terrain_grass_block_center", "terrain_grass_block_left", "terrain_grass_block_right",
	"terrain_grass_horizontal_left", "terrain_grass_horizontal_middle", "terrain_grass_horizontal_right",
]
const DECOR: Array[String] = [
	"bush", "fence", "sign_right", "rock", "mushroom_red", "door_closed", "door_closed_top", "flag_green_a",
]

var _coords: Dictionary[String, Vector2i] = {}


func _init() -> void:
	_setup_input()
	_read_atlas()
	var tileset := _build_tileset()
	ResourceSaver.save(tileset, "res://game/level/tileset.tres")
	var bullet := _save_scene(_build_bullet(), "res://game/objects/bullet.tscn")
	var scenes: Dictionary[String, PackedScene] = {
		"player": _save_scene(_build_player(bullet), "res://game/player/player.tscn"),
		"coin": _save_scene(_build_coin(), "res://game/objects/coin.tscn"),
		"spikes": _save_scene(_build_spikes(), "res://game/objects/spikes.tscn"),
		"crate": _save_scene(_build_crate(), "res://game/objects/crate.tscn"),
		"enemy": _save_scene(_build_enemy(), "res://game/objects/enemy.tscn"),
		"platform": _save_scene(_build_platform(), "res://game/objects/moving_platform.tscn"),
		"hud": _save_scene(_build_hud(), "res://game/ui/hud.tscn"),
	}
	var level_path := "res://game/level/level.tscn"
	_save_scene(_build_level(load("res://game/level/tileset.tres"), scenes), level_path)
	var uid := ResourceLoader.get_resource_uid(level_path)
	var main := ResourceUID.id_to_text(uid) if uid != ResourceUID.INVALID_ID else level_path
	ProjectSettings.set_setting("application/run/main_scene", main)
	print("save settings: ", ProjectSettings.save())
	quit()


# --- helpers ---------------------------------------------------------------

func _add(parent: Node, child: Node, owner: Node, unique: bool = false) -> Node:
	if child.name.is_empty():
		child.name = child.get_class()
	parent.add_child(child)
	child.owner = owner
	child.unique_name_in_owner = unique
	return child


func _named(node: Node, node_name: String) -> Node:
	node.name = node_name
	return node


func _instance(parent: Node, scene: PackedScene, owner: Node, node_name: String, pos: Vector2) -> Node2D:
	var node := scene.instantiate() as Node2D
	node.name = node_name
	node.position = pos
	parent.add_child(node)
	node.owner = owner
	return node


func _save_scene(root: Node, path: String) -> PackedScene:
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	print(path, ": ", error_string(err))
	root.free()
	return load(path) as PackedScene


func _sprite(texture_path: String, pos: Vector2 = Vector2.ZERO) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(texture_path)
	sprite.position = pos
	return sprite


func _shape(shape: Shape2D, pos: Vector2 = Vector2.ZERO) -> CollisionShape2D:
	var node := CollisionShape2D.new()
	node.shape = shape
	node.position = pos
	return node


func _rect(size: Vector2) -> RectangleShape2D:
	var shape := RectangleShape2D.new()
	shape.size = size
	return shape


func _circle(radius: float) -> CircleShape2D:
	var shape := CircleShape2D.new()
	shape.radius = radius
	return shape


func _frames(animations: Dictionary[String, Array], fps: float) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim_name: String in animations:
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, fps)
		frames.set_animation_loop(anim_name, true)
		for path: String in animations[anim_name]:
			frames.add_frame(anim_name, load(path))
	return frames


func _library(anim_name: String, animation: Animation) -> AnimationLibrary:
	var library := AnimationLibrary.new()
	library.add_animation(anim_name, animation)
	return library


func _value_track(animation: Animation, path: String, keys: Array, discrete: bool = false) -> void:
	var track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(track, path)
	if discrete:
		animation.value_track_set_update_mode(track, Animation.UPDATE_DISCRETE)
	for i in range(0, keys.size(), 2):
		animation.track_insert_key(track, keys[i], keys[i + 1])


# --- input and tiles -------------------------------------------------------

func _setup_input() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_add_action("shoot", [KEY_J, KEY_X])
	_add_action("pause", [KEY_ESCAPE, KEY_P])


func _add_action(action: String, keys: Array[Key]) -> void:
	var events: Array = []  # ProjectSettings stores an untyped Array of events.
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		events.append(event)
	ProjectSettings.set_setting("input/" + action, {"deadzone": 0.2, "events": events})


func _read_atlas() -> void:
	var parser := XMLParser.new()
	parser.open(SHEET_XML)
	while parser.read() == OK:
		if parser.get_node_type() != XMLParser.NODE_ELEMENT or parser.get_node_name() != "SubTexture":
			continue
		var x := int(parser.get_named_attribute_value("x"))
		var y := int(parser.get_named_attribute_value("y"))
		_coords[parser.get_named_attribute_value("name")] = Vector2i(x / (TILE + 1), y / (TILE + 1))


func _build_tileset() -> TileSet:
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(TILE, TILE)
	tileset.add_physics_layer()
	var source := TileSetAtlasSource.new()
	source.texture = load(SHEET)
	source.texture_region_size = Vector2i(TILE, TILE)
	source.separation = Vector2i(1, 1)
	tileset.add_source(source, 0)
	var half := TILE / 2.0
	var square := PackedVector2Array([
		Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)])
	for tile_name in SOLID + DECOR:
		source.create_tile(_coords[tile_name])
	for tile_name in SOLID:
		var data := source.get_tile_data(_coords[tile_name], 0)
		data.add_collision_polygon(0)
		data.set_collision_polygon_points(0, 0, square)
	return tileset


# --- object scenes ---------------------------------------------------------

func _build_bullet() -> Node:
	var root := _named(Area2D.new(), "Bala") as Area2D
	root.set_script(load("res://game/objects/bullet.gd"))
	root.collision_layer = 0
	root.collision_mask = 1
	_add(root, _named(_sprite(TILES + "fireball.png"), "Sprite2D"), root)
	_add(root, _named(_shape(_circle(14.0)), "CollisionShape2D"), root)
	var notifier := VisibleOnScreenNotifier2D.new()
	notifier.rect = Rect2(-16, -16, 32, 32)
	_add(root, notifier, root, true)
	return root


func _build_player(bullet: PackedScene) -> Node:
	var root := _named(CharacterBody2D.new(), "Personagem") as CharacterBody2D
	root.set_script(load("res://game/player/player.gd"))
	root.set("bullet_scene", bullet)
	root.collision_layer = 2
	root.collision_mask = 1
	var sprite := AnimatedSprite2D.new()
	var frames: Dictionary[String, Array] = {
		"parado": [CHARS + "character_beige_idle.png"],
		"correndo": [CHARS + "character_beige_walk_a.png", CHARS + "character_beige_walk_b.png"],
		"pulando": [CHARS + "character_beige_jump.png"],
	}
	var sprite_frames := _frames(frames, 8.0)
	ResourceSaver.save(sprite_frames, "res://game/player/player_frames.tres")
	sprite.sprite_frames = load("res://game/player/player_frames.tres")
	sprite.animation = &"parado"
	sprite.position = Vector2(0, -64)
	_add(root, sprite, root, true)
	var capsule := CapsuleShape2D.new()
	capsule.radius = 30.0
	capsule.height = 94.0
	_add(root, _named(_shape(capsule, Vector2(0, -47)), "CollisionShape2D"), root)
	_add(root, _build_camera(), root)
	var timer := _named(Timer.new(), "Invencibilidade") as Timer
	timer.wait_time = 1.0
	timer.one_shot = true
	_add(root, timer, root, true)
	var muzzle := _named(Marker2D.new(), "Arma") as Marker2D
	muzzle.position = Vector2(48, -52)
	_add(root, muzzle, root, true)
	var blink := Animation.new()
	blink.length = 0.2
	blink.loop_mode = Animation.LOOP_LINEAR
	_value_track(blink, "AnimatedSprite2D:modulate",
		[0.0, Color.WHITE, 0.1, Color(1, 1, 1, 0.25), 0.2, Color.WHITE])
	var player := AnimationPlayer.new()
	player.add_animation_library("", _library("piscar", blink))
	_add(root, player, root, true)
	return root


func _build_camera() -> Camera2D:
	var camera := Camera2D.new()
	camera.position = Vector2(0, -120)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = LEVEL_W * TILE
	camera.limit_bottom = LEVEL_H * TILE
	return camera


func _build_coin() -> Node:
	var root := _named(Area2D.new(), "Moeda") as Area2D
	root.set_script(load("res://game/objects/coin.gd"))
	root.collision_layer = 0
	root.collision_mask = 2
	var sprite := _named(_sprite("res://game/objects/coin_sheet.png"), "Sprite2D") as Sprite2D
	sprite.hframes = 4
	_add(root, sprite, root, true)
	_add(root, _named(_shape(_circle(20.0)), "CollisionShape2D"), root)
	var sound := AudioStreamPlayer2D.new()
	sound.stream = load(SOUNDS + "sfx_coin.ogg")
	_add(root, sound, root, true)
	var spin := Animation.new()
	spin.length = 0.6
	spin.loop_mode = Animation.LOOP_LINEAR
	_value_track(spin, "Sprite2D:frame", [0.0, 0, 0.15, 1, 0.3, 2, 0.45, 3], true)
	_value_track(spin, "Sprite2D:scale",
		[0.0, Vector2.ONE, 0.3, Vector2(1.1, 1.1), 0.6, Vector2.ONE])
	var player := AnimationPlayer.new()
	player.add_animation_library("", _library("girar", spin))
	_add(root, player, root, true)
	return root


func _build_spikes() -> Node:
	var root := _named(Area2D.new(), "Espinhos") as Area2D
	root.set_script(load("res://game/objects/spikes.gd"))
	root.collision_layer = 0
	root.collision_mask = 2
	_add(root, _named(_sprite(TILES + "spikes.png", Vector2(0, -32)), "Sprite2D"), root)
	_add(root, _named(_shape(_rect(Vector2(56, 26)), Vector2(0, -13)), "CollisionShape2D"), root)
	return root


func _build_crate() -> Node:
	var root := _named(RigidBody2D.new(), "Caixa") as RigidBody2D
	root.set_script(load("res://game/objects/crate.gd"))
	root.collision_layer = 1
	root.collision_mask = 1
	_add(root, _named(_sprite(TILES + "block_planks.png"), "Sprite2D"), root)
	_add(root, _named(_shape(_rect(Vector2(64, 64))), "CollisionShape2D"), root)
	return root


func _build_enemy() -> Node:
	var root := _named(CharacterBody2D.new(), "Inimigo") as CharacterBody2D
	root.set_script(load("res://game/objects/enemy.gd"))
	root.collision_layer = 4
	root.collision_mask = 1
	var sprite := AnimatedSprite2D.new()
	var frames: Dictionary[String, Array] = {
		"andando": [ENEMIES + "slime_normal_walk_a.png", ENEMIES + "slime_normal_walk_b.png"],
	}
	sprite.sprite_frames = _frames(frames, 4.0)
	sprite.animation = &"andando"
	sprite.position = Vector2(0, -32)
	_add(root, sprite, root, true)
	_add(root, _named(_shape(_rect(Vector2(52, 40)), Vector2(0, -20)), "CollisionShape2D"), root)
	var ray := RayCast2D.new()
	ray.position = Vector2(-30, -8)
	ray.target_position = Vector2(0, 40)
	_add(root, ray, root, true)
	return root


func _build_platform() -> Node:
	var root := _named(Node2D.new(), "PlataformaMovel") as Node2D
	var body := _named(AnimatableBody2D.new(), "Plataforma") as AnimatableBody2D
	_add(root, body, root)
	_add(body, _named(_sprite(TILES + "terrain_grass_horizontal_left.png", Vector2(-64, 0)), "Esquerda"), root)
	_add(body, _named(_sprite(TILES + "terrain_grass_horizontal_middle.png"), "Meio"), root)
	_add(body, _named(_sprite(TILES + "terrain_grass_horizontal_right.png", Vector2(64, 0)), "Direita"), root)
	_add(body, _named(_shape(_rect(Vector2(192, 64))), "CollisionShape2D"), root)
	var move := Animation.new()
	move.length = 3.0
	move.loop_mode = Animation.LOOP_LINEAR
	_value_track(move, "Plataforma:position",
		[0.0, Vector2.ZERO, 1.5, Vector2(384, 0), 3.0, Vector2.ZERO])
	var player := AnimationPlayer.new()
	player.add_animation_library("", _library("ir_e_voltar", move))
	player.autoplay = "ir_e_voltar"
	_add(root, player, root)
	return root


# --- HUD -------------------------------------------------------------------

func _build_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = load(FONT)
	theme.default_font_size = 40
	theme.set_color("font_outline_color", "Label", Color.BLACK)
	theme.set_constant("outline_size", "Label", 10)
	var states: Dictionary[String, String] = {
		"normal": "button_rectangle_depth_flat", "hover": "button_rectangle_depth_gradient",
		"focus": "button_rectangle_depth_gradient", "pressed": "button_rectangle_flat",
	}
	for state: String in states:
		var box := StyleBoxTexture.new()
		box.texture = load(UI + "PNG/Yellow/Default/" + states[state] + ".png")
		box.set_texture_margin_all(16)
		box.set_content_margin_all(16)
		theme.set_stylebox(state, "Button", box)
	theme.set_color("font_color", "Button", Color("3b2a12"))
	theme.set_color("font_hover_color", "Button", Color("3b2a12"))
	theme.set_color("font_focus_color", "Button", Color("3b2a12"))
	theme.set_color("font_pressed_color", "Button", Color("3b2a12"))
	theme.set_stylebox("background", "ProgressBar", _flat(Color("2b2b3a"), 10))
	theme.set_stylebox("fill", "ProgressBar", _flat(Color("e5484d"), 10))
	theme.set_stylebox("panel", "PanelContainer", _flat(Color("f6ecd2"), 18))
	return theme


func _flat(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(24)
	return box


func _build_hud() -> Node:
	var root := _named(CanvasLayer.new(), "HUD") as CanvasLayer
	root.set_script(load("res://game/ui/hud.gd"))
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	var screen := _named(Control.new(), "Tela") as Control
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.theme = _build_theme()
	_add(root, screen, root)
	var bar := _named(HBoxContainer.new(), "Barra") as HBoxContainer
	bar.position = Vector2(48, 36)
	bar.add_theme_constant_override("separation", 16)
	_add(screen, bar, root)
	var coin_icon := _named(TextureRect.new(), "IconeMoeda") as TextureRect
	coin_icon.texture = load(TILES + "hud_coin.png")
	_add(bar, coin_icon, root)
	var coins := _named(Label.new(), "Moedas") as Label
	coins.text = "0"
	coins.custom_minimum_size = Vector2(140, 0)
	var digits := SystemFont.new()
	digits.font_names = PackedStringArray(["Arial Rounded MT Bold", "Arial"])
	digits.font_weight = 800
	coins.add_theme_font_override("font", digits)
	coins.add_theme_font_size_override("font_size", 52)
	_add(bar, coins, root, true)
	var heart := _named(TextureRect.new(), "IconeVida") as TextureRect
	heart.texture = load(TILES + "hud_heart.png")
	_add(bar, heart, root)
	var health := _named(ProgressBar.new(), "Vida") as ProgressBar
	health.custom_minimum_size = Vector2(320, 40)
	health.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	health.show_percentage = false
	health.max_value = 3
	health.value = 3
	_add(bar, health, root, true)
	_build_pause_menu(screen, root)
	return root


func _build_pause_menu(parent: Control, owner: Node) -> void:
	var menu := _named(Control.new(), "MenuPausa") as Control
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.visible = false  # the HUD shows it on pause
	_add(parent, menu, owner, true)
	var shade := _named(ColorRect.new(), "Sombra") as ColorRect
	shade.color = Color(0, 0, 0, 0.5)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(shade)
	var center := _named(CenterContainer.new(), "Centro") as CenterContainer
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var panel := _named(PanelContainer.new(), "Painel") as PanelContainer
	center.add_child(panel)
	var column := _named(VBoxContainer.new(), "Coluna") as VBoxContainer
	column.add_theme_constant_override("separation", 20)
	panel.add_child(column)
	var title := _named(Label.new(), "Titulo") as Label
	title.text = "Pausado"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color("3b2a12"))
	title.add_theme_constant_override("outline_size", 0)
	column.add_child(title)
	for button_name: String in ["Continuar", "Sair"]:
		var button := _named(Button.new(), button_name) as Button
		button.text = button_name
		button.custom_minimum_size = Vector2(380, 96)
		column.add_child(button)
	for node: Node in [shade, center, panel, column, title]:
		node.owner = owner
	for button_name: String in ["Continuar", "Sair"]:
		var button := column.get_node(button_name)
		button.owner = owner
		button.unique_name_in_owner = true


# --- level -----------------------------------------------------------------

func _build_level(tileset: TileSet, scenes: Dictionary[String, PackedScene]) -> Node:
	var root := _named(Node2D.new(), "Fase") as Node2D
	root.set_script(load("res://game/level/level.gd"))
	_add(root, _build_mountains(), root)
	_add_children_owner(root.get_node("Montanhas"), root)
	_add(root, _build_fundo(tileset), root)
	_add(root, _build_chao(tileset), root)
	var spawn := _named(Marker2D.new(), "Nascimento") as Marker2D
	spawn.position = Vector2(3 * TILE + TILE / 2.0, GROUND_Y)
	_add(root, spawn, root, true)
	for x: int in [15, 16]:
		_instance(root, scenes["spikes"], root, "Espinhos%d" % (x - 14), _on_ground(x))
	var coin_tiles: Array[Vector2i] = [
		Vector2i(8, GROUND_ROW), Vector2i(10, GROUND_ROW), Vector2i(12, GROUND_ROW),
		Vector2i(26, LEDGE_ROW), Vector2i(29, LEDGE_ROW),
		Vector2i(41, GROUND_ROW), Vector2i(42, GROUND_ROW), Vector2i(43, GROUND_ROW)]
	for i in coin_tiles.size():
		var tile := coin_tiles[i]
		_instance(root, scenes["coin"], root, "Moeda%d" % (i + 1), Vector2(tile.x * TILE + TILE / 2.0, tile.y * TILE - 80))
	_instance(root, scenes["crate"], root, "Caixa", Vector2(20 * TILE + TILE / 2.0, 9 * TILE))
	_instance(root, scenes["enemy"], root, "Inimigo", Vector2(28 * TILE, LEDGE_ROW * TILE))
	_instance(root, scenes["platform"], root, "PlataformaMovel", Vector2(48 * TILE, 9 * TILE + TILE / 2.0))
	var player := _instance(root, scenes["player"], root, "Personagem", spawn.position)
	player.unique_name_in_owner = true
	var world_score := _named(Label.new(), "PlacarNoMundo") as Label
	world_score.text = "Moedas: 0"
	world_score.visible = false  # Fase.score_in_world turns it on
	world_score.position = Vector2(10 * TILE, 11 * TILE)
	world_score.add_theme_font_override("font", load(FONT))
	world_score.add_theme_font_size_override("font_size", 48)
	world_score.add_theme_constant_override("outline_size", 10)
	world_score.add_theme_color_override("font_outline_color", Color.BLACK)
	_add(root, world_score, root, true)
	_add(root, _build_front(), root)
	_add_children_owner(root.get_node("Frente"), root)
	var hud := _instance_any(root, scenes["hud"], root, "HUD")
	hud.unique_name_in_owner = true
	return root


func _instance_any(parent: Node, scene: PackedScene, owner: Node, node_name: String) -> Node:
	var node := scene.instantiate()
	node.name = node_name
	parent.add_child(node)
	node.owner = owner
	return node


func _add_children_owner(node: Node, owner: Node) -> void:
	for child in node.get_children():
		child.owner = owner


func _on_ground(x: int) -> Vector2:
	return Vector2(x * TILE + TILE / 2.0, GROUND_Y)


func _build_mountains() -> Parallax2D:
	var layer := _named(Parallax2D.new(), "Montanhas") as Parallax2D
	layer.scroll_scale = Vector2(0.3, 1.0)
	var scale := 2.125
	var size := 256.0 * scale
	var hills_crop := 110.0  # the hills image is plain white above this row
	var hills_y := GROUND_Y + 40.0 - (256.0 - hills_crop) * scale  # bottom hidden behind the ground
	var clouds_y := hills_y - size + 4.0
	var rows: Array[Array] = [
		["background_clouds", clouds_y, 0.0],
		["background_solid_sky", clouds_y - size + 20.0, 0.0],  # drawn over the top edge of the clouds
		["background_color_hills", hills_y, hills_crop],
	]
	for row_data in rows:
		var row_name: String = row_data[0]
		var crop: float = row_data[2]
		var row := _named(_sprite(BGS + row_name + ".png", Vector2(0, row_data[1])), row_name.trim_prefix("background_")) as Sprite2D
		row.centered = false
		row.scale = Vector2(scale, scale)
		row.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		row.region_enabled = true
		row.region_rect = Rect2(0, crop, 256 * 8, 256 - crop)
		layer.add_child(row)
	return layer


func _build_front() -> Parallax2D:
	var layer := _named(Parallax2D.new(), "Frente") as Parallax2D
	layer.scroll_scale = Vector2(1.4, 1.0)
	layer.repeat_size = Vector2(1400, 0)
	layer.repeat_times = 6
	layer.z_index = 10
	for i in 3:
		var bush := _named(_sprite(TILES + "bush.png", Vector2(200 + i * 460, GROUND_Y + 150)), "Arbusto%d" % (i + 1)) as Sprite2D
		bush.scale = Vector2(3, 3)
		layer.add_child(bush)
	return layer


func _build_chao(tileset: TileSet) -> TileMapLayer:
	var layer := _named(TileMapLayer.new(), "Chao") as TileMapLayer
	layer.tile_set = tileset
	for x in range(1, LEVEL_W - 1):
		_cell(layer, x, GROUND_ROW, "terrain_grass_block_top")
		for y in range(GROUND_ROW + 1, LEVEL_H):
			_cell(layer, x, y, "terrain_grass_block_center")
	for x: int in [0, LEVEL_W - 1]:
		_cell(layer, x, 8, "terrain_grass_block_top")
		for y in range(9, LEVEL_H):
			_cell(layer, x, y, "terrain_grass_block_center")
	_cell(layer, 24, LEDGE_ROW, "terrain_grass_horizontal_left")
	for x in range(25, 31):
		_cell(layer, x, LEDGE_ROW, "terrain_grass_horizontal_middle")
	_cell(layer, 31, LEDGE_ROW, "terrain_grass_horizontal_right")
	_cell(layer, 36, 12, "terrain_grass_block_top_left")
	_cell(layer, 37, 12, "terrain_grass_block_top_right")
	_cell(layer, 36, 13, "terrain_grass_block_left")
	_cell(layer, 37, 13, "terrain_grass_block_right")
	_cell(layer, 36, GROUND_ROW, "terrain_grass_block_center")
	_cell(layer, 37, GROUND_ROW, "terrain_grass_block_center")
	return layer


func _build_fundo(tileset: TileSet) -> TileMapLayer:
	var layer := _named(TileMapLayer.new(), "Fundo") as TileMapLayer
	layer.tile_set = tileset
	layer.collision_enabled = false
	var decor: Dictionary[Vector2i, String] = {
		Vector2i(2, 13): "sign_right", Vector2i(5, 13): "bush", Vector2i(6, 13): "fence",
		Vector2i(7, 13): "fence", Vector2i(33, 13): "bush", Vector2i(40, 13): "rock",
		Vector2i(44, 13): "mushroom_red", Vector2i(58, 13): "flag_green_a",
		Vector2i(60, 12): "door_closed_top", Vector2i(60, 13): "door_closed",
	}
	for cell: Vector2i in decor:
		_cell(layer, cell.x, cell.y, decor[cell])
	return layer


func _cell(layer: TileMapLayer, x: int, y: int, tile_name: String) -> void:
	layer.set_cell(Vector2i(x, y), 0, _coords[tile_name])
