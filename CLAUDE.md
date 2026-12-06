# CLAUDE.md

Demo project for video #11, "Os principais nodes para você criar o seu jogo 2D" (theme `nodes-2d`).
It is a small platformer level. It supplies editor screenshots (`captura-godot`), short gameplay
clips and the level layers for the `FaseNodes` component in `remotion-anim`. The level layout and
node tree follow `remotion-anim/material/direcao-nodes-2d.md` and `[^visual-15]` in the script.
After the video, `arquivar-video` sends this folder to the Recycle Bin.

## Stack

- Godot 4.7.2, GDScript 2.0, Forward+ on D3D12, viewport 1920×1080 (`canvas_items` stretch).
- Art: Kenney New Platformer Pack 1.1 and UI Pack 2.0 (CC0), in `assets/kenney/{platformer,ui}/`.
  Use the `Default` sizes (tiles 64 px, characters 128 px). Do not recolor to the channel palette.
- No tests and no linter: this is a throwaway demo.

## Rules

- Code is in English: identifiers, comments, file and folder names. Only on-screen text is in
  Brazilian Portuguese.
- Code lives in `game/`. One scene per object (`player.tscn`, `coin.tscn`, …) and `level.tscn`.
- Static typing everywhere. No magic numbers or strings: input actions, groups and animation
  names are `const`.
- Signals up, calls down. Events are past tense; handlers are `_on_<source>_<signal>`.
- Prefer nodes over `_draw`. What is fixed (layout, values) is built in the scene with values in
  the Inspector, not created at runtime.
- `%UniqueName` instead of node paths. Load resources by `uid://`.
- `set_process(false)` unless needed; movement in `_physics_process`. Use `queue_free()`.
- Edit `project.godot` through the editor or a `ProjectSettings` script, not by hand.

## The game

`tools/build_game.gd` builds everything from code: the input map, `game/level/tileset.tres` and
all scenes. To change a scene, change the builder and run it again (it overwrites the scenes):

```bash
"$GODOT4_BIN" --headless --path . --script res://tools/build_game.gd
```

- Node names are in Portuguese (`Fase`, `Chao`, `Fundo`, `Personagem`, `Moeda1`, `HUD`…) because
  the scene tree appears on screen in the video. Scripts, files and identifiers stay in English.
- Scenes built by the script reference files by path, not `uid://`: a `--script` run has no
  UID cache. The editor adds the UIDs when a scene is saved there. This is accepted for this demo.
- Controls: A/D or arrows move, Space/W/Up jumps, J/X shoots, Esc/P pauses.
- Switches for the video clips (Inspector): `Caixa.fight_physics` (the script sets the position
  every frame and the crate shakes), `Fase.score_in_world` (a score label inside the world, left
  behind by the camera), and the `Camera2D` smoothing and limits on `Personagem`.

## Video clips

`tools/clips/director.gd` sets up the level for each clip and presses the input actions on a
timeline. `tools/clips/record.py` records with the Movie Maker (`--write-movie`, 30 fps,
1920×1080) and converts to H.264 in `remotion-anim/public/assets/nodes-2d/clipes/<clip>.mp4`:

```bash
python tools/clips/record.py            # every clip
python tools/clips/record.py bala       # one clip
```

A new clip is a new entry in `_clips` of the director. `caixa-briga` and `inimigo-raio` run with
`--debug-collisions`.

## Level layers

`tools/layers/export_layers.tscn` renders each layer of the level (4096×1088, transparent) and
`fase.json` (object positions, collision rectangles, ground rectangles, camera limits) into
`remotion-anim/public/assets/nodes-2d/fase/`. Run again after a change to the level:

```bash
"$GODOT4_BIN" --path . --windowed --resolution 640x360 res://tools/layers/export_layers.tscn -- --out=D:/code/guara/remotion-anim/public/assets/nodes-2d/fase
```

## Godot CLI

Binary: `$GODOT4_BIN`. Import after adding assets:

```bash
"$GODOT4_BIN" --headless --path . --import
```
