# Nodes 2D demo

Uma fase curta de plataforma feita na **Godot 4.8** para o vídeo
**"Os principais nodes para você criar o seu jogo 2D"**.

**Versão do Godot:** Godot 4.8

![Gameplay](docs/screenshots/gameplay.gif)

## Capturas de tela

| | |
|---|---|
| ![Pulo e moedas](docs/screenshots/pulo.png) | ![Parallax](docs/screenshots/parallax.png) |
| Pulo, moedas e o HUD | Fundo com parallax e plataformas |
| ![Porta e bandeira](docs/screenshots/porta.png) | ![Formas de colisão](docs/screenshots/colisoes.png) |
| Espinhos e o fim da fase | Formas de colisão visíveis (`--debug-collisions`) |
| ![Caixa caindo](docs/screenshots/caixa.png) | |
| Caixa com física (`RigidBody2D`) | |

## O que tem na fase

| Objeto | Node principal | Arquivos |
|---|---|---|
| Personagem | `CharacterBody2D` + `AnimatedSprite2D` + `Camera2D` + `Timer` | [`player.tscn`](game/player/player.tscn) · [`player.gd`](game/player/player.gd) |
| Chão e fundo | `TileMapLayer` | [`level.tscn`](game/level/level.tscn) · [`tileset.tres`](game/level/tileset.tres) |
| Plataforma que se move | `AnimatableBody2D` + `AnimationPlayer` | [`moving_platform.tscn`](game/objects/moving_platform.tscn) |
| Caixa | `RigidBody2D` | [`crate.tscn`](game/objects/crate.tscn) · [`crate.gd`](game/objects/crate.gd) |
| Moedas | `Area2D` + `AudioStreamPlayer2D` + `AnimationPlayer` | [`coin.tscn`](game/objects/coin.tscn) · [`coin.gd`](game/objects/coin.gd) |
| Espinhos | `Area2D` | [`spikes.tscn`](game/objects/spikes.tscn) · [`spikes.gd`](game/objects/spikes.gd) |
| Bala | `Area2D` + `VisibleOnScreenNotifier2D` | [`bullet.tscn`](game/objects/bullet.tscn) · [`bullet.gd`](game/objects/bullet.gd) |
| Inimigo | `CharacterBody2D` + `RayCast2D` | [`enemy.tscn`](game/objects/enemy.tscn) · [`enemy.gd`](game/objects/enemy.gd) |
| Céu e montanhas | `Parallax2D` | [`level.tscn`](game/level/level.tscn) |
| Placar, vida e menu de pausa | `CanvasLayer` + nodes `Control` | [`hud.tscn`](game/ui/hud.tscn) · [`hud.gd`](game/ui/hud.gd) |

## Como executar

1. Instale a [Godot 4.8](https://godotengine.org/download) (versão padrão, sem .NET).
2. Clone o repositório:
   ```bash
   git clone https://github.com/GuaraProductions/demonstracao-plataforma.git
   ```
3. Abra a Godot, clique em **Importar** e escolha o arquivo [`project.godot`](project.godot).
4. Pressione `F5` para jogar.

### Controles

| Ação | Teclas |
|---|---|
| Andar | `A` / `D` ou setas |
| Pular | `Espaço`, `W` ou seta para cima |
| Atirar | `J` ou `X` |
| Pausar | `Esc` ou `P` |

## Estrutura

- [`game/`](game/) — cenas e scripts do jogo ([`level/`](game/level/), [`player/`](game/player/), [`objects/`](game/objects/), [`ui/`](game/ui/))
- [`tools/`](tools/) — [`build_game.gd`](tools/build_game.gd) (monta as cenas por código), [`clips/`](tools/clips/) e [`layers/`](tools/layers/) do vídeo
- [`assets/`](assets/) — arte da Kenney (CC0)
- [`docs/screenshots/`](docs/screenshots/) — GIF e capturas de tela deste README

As cenas são geradas pelo script [`tools/build_game.gd`](tools/build_game.gd). Para alterar uma cena, edite o script e rode:

```bash
godot --headless --path . --script res://tools/build_game.gd
```

## Licença

O código está sob a [licença MIT](LICENSE). A arte é dos packs
[New Platformer Pack](https://kenney.nl/assets/new-platformer-pack) e
[UI Pack](https://kenney.nl/assets/ui-pack) da Kenney, em domínio público (CC0).
