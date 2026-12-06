extends Node
## Exports the level as transparent PNG layers (the whole level, 4096x1088) and fase.json with the
## position and collision rectangle of every object, for the FaseNodes component in remotion-anim.
## Run (not headless: it needs the renderer):
##   godot --path . res://tools/layers/export_layers.tscn -- --out=<folder>

const LEVEL_SCENE := preload("res://game/level/level.tscn")
const SIZE := Vector2i(64 * 64, 17 * 64)
const SCREEN := Vector2i(1920, 1080)
## Decor cells of Fundo that belong to the "porta" layer (the door and the flag at the end).
const DOOR_CELLS: Array[Vector2i] = [Vector2i(58, 13), Vector2i(60, 12), Vector2i(60, 13)]

## Layer name -> the level children it shows. Fundo is split into "decoracao" and "porta".
const LAYERS: Dictionary = {
	"ceu": ["Montanhas"],
	"decoracao": ["Fundo"],
	"porta": ["Fundo"],
	"chao": ["Chao"],
	"espinhos": ["Espinhos1", "Espinhos2"],
	"moedas": ["Moeda1", "Moeda2", "Moeda3", "Moeda4", "Moeda5", "Moeda6", "Moeda7", "Moeda8"],
	"caixa": ["Caixa"],
	"inimigo": ["Inimigo"],
	"plataforma": ["PlataformaMovel"],
	"personagem": ["Personagem"],
	"frente": ["Frente"],
	"hud": ["HUD"],
}

var _out := ""
var _viewport: SubViewport
var _level: Node2D
var _fundo_cells: Dictionary = {}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=").trim_suffix("/") + "/"
	if _out.is_empty():
		push_error("Pass --out=<folder>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_viewport = SubViewport.new()
	_viewport.size = SIZE
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	_level = LEVEL_SCENE.instantiate()
	_viewport.add_child(_level)
	_level.process_mode = Node.PROCESS_MODE_DISABLED
	var fundo: TileMapLayer = _level.get_node("Fundo")
	for cell in fundo.get_used_cells():
		_fundo_cells[cell] = [fundo.get_cell_source_id(cell), fundo.get_cell_atlas_coords(cell)]
	await _export_all()
	_write_json()
	get_tree().quit()


func _export_all() -> void:
	for layer: String in LAYERS:
		_show_only(LAYERS[layer])
		_filter_fundo(layer)
		for i in 4:
			await RenderingServer.frame_post_draw
		var img := _viewport.get_texture().get_image()
		if layer == "hud":
			img = img.get_region(Rect2i(Vector2i.ZERO, SCREEN))
		var err := img.save_png(_out + layer + ".png")
		print("layer %s %s err=%d" % [layer, img.get_size(), err])


func _show_only(names: Array) -> void:
	for child in _level.get_children():
		var shown := names.has(String(child.name))
		if child is CanvasItem:
			child.visible = shown
		elif child is CanvasLayer:
			child.visible = shown


func _filter_fundo(layer: String) -> void:
	var fundo: TileMapLayer = _level.get_node("Fundo")
	fundo.clear()
	for cell: Vector2i in _fundo_cells:
		var is_door := DOOR_CELLS.has(cell)
		if (layer == "porta" and is_door) or (layer != "porta" and not is_door):
			fundo.set_cell(cell, _fundo_cells[cell][0], _fundo_cells[cell][1])


## fase.json: level size, spawn, camera limits and every object's position and collision rect.
func _write_json() -> void:
	var objects := {}
	for child in _level.get_children():
		if not child is Node2D or child is TileMapLayer or child is Parallax2D:
			continue
		var entry := {"x": child.global_position.x, "y": child.global_position.y}
		var rect := _collision_rect(child)
		if rect.has_area():
			entry["colisao"] = [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
		objects[String(child.name)] = entry
	var camera: Camera2D = _level.get_node("Personagem/Camera2D")
	var data := {
		"tamanho": [SIZE.x, SIZE.y],
		"tela": [SCREEN.x, SCREEN.y],
		"tile": 64,
		"camadas": LAYERS.keys(),
		"camera": {"limites": [camera.limit_left, camera.limit_top, camera.limit_right, camera.limit_bottom],
			"offset": [camera.position.x, camera.position.y]},
		"chao_colisao": _ground_rects(),
		"objetos": objects,
	}
	var f := FileAccess.open(_out + "fase.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "  "))
	print("fase.json %d objects" % objects.size())


func _collision_rect(node: Node) -> Rect2:
	var result := Rect2()
	for shape: CollisionShape2D in node.find_children("*", "CollisionShape2D", true, false):
		if shape.shape == null:
			continue
		var r := shape.global_transform * shape.shape.get_rect()
		result = r if not result.has_area() else result.merge(r)
	return result


## The solid ground as rectangles of tiles in rows (merged runs of cells with collision).
func _ground_rects() -> Array:
	var chao: TileMapLayer = _level.get_node("Chao")
	var rows := {}
	for cell in chao.get_used_cells():
		var data := chao.get_cell_tile_data(cell)
		if data and data.get_collision_polygons_count(0) > 0:
			rows.get_or_add(cell.y, []).append(cell.x)
	var rects := []
	for y: int in rows:
		var xs: Array = rows[y]
		xs.sort()
		var start: int = xs[0]
		var prev: int = xs[0]
		for x: int in xs.slice(1) + [1 << 20]:
			if x != prev + 1:
				rects.append([start * 64, y * 64, (prev - start + 1) * 64, 64])
				start = x
			prev = x
	return rects
