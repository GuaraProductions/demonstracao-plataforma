# Nodes 2D: demo do Guará Programador

Uma fase curta de plataforma feita na **Godot 4.7** para o vídeo
**"Os principais nodes para você criar o seu jogo 2D"** do canal
**Guará Programador**.
Cada objeto da fase mostra um node que o vídeo explica.

![Gameplay](docs/screenshots/gameplay.gif)

## Prints

| | |
|---|---|
| ![Pulo e moedas](docs/screenshots/pulo.png) | ![Parallax](docs/screenshots/parallax.png) |
| Pulo, moedas e o HUD | Fundo com parallax e plataformas |
| ![Porta e bandeira](docs/screenshots/porta.png) | ![Formas de colisão](docs/screenshots/colisoes.png) |
| Espinhos e o fim da fase | Formas de colisão visíveis (`--debug-collisions`) |
| ![Caixa caindo](docs/screenshots/caixa.png) | |
| Caixa com física (`RigidBody2D`) | |

## O que tem na fase

| Objeto | Node principal |
|---|---|
| Personagem | `CharacterBody2D` + `AnimatedSprite2D` + `Camera2D` + `Timer` |
| Chão e fundo | `TileMapLayer` |
| Plataforma que se move | `AnimatableBody2D` + `AnimationPlayer` |
| Caixa | `RigidBody2D` |
| Moedas | `Area2D` + `AudioStreamPlayer2D` + `AnimationPlayer` |
| Espinhos | `Area2D` |
| Bala | `Area2D` + `VisibleOnScreenNotifier2D` |
| Inimigo | `CharacterBody2D` + `RayCast2D` |
| Céu e montanhas | `Parallax2D` |
| Placar, vida e menu de pausa | `CanvasLayer` + nodes `Control` |

## Como rodar

1. Instale a [Godot 4.7](https://godotengine.org/download) (versão padrão, sem .NET).
2. Abra a Godot, clique em **Import** e escolha o `project.godot` desta pasta.
3. Aperte **F5** para jogar.

| Ação | Teclas |
|---|---|
| Andar | A / D ou setas |
| Pular | Espaço, W ou seta para cima |
| Atirar | J ou X |
| Pausar | Esc ou P |

## Estrutura

```
game/      cenas e scripts do jogo (level, player, objects, ui)
tools/     build_game.gd (monta as cenas por código), clipes e camadas do vídeo
assets/    arte da Kenney (CC0)
docs/      prints deste README
```

As cenas saem do script `tools/build_game.gd`. Para mudar uma cena, mude o script e rode:

```bash
godot --headless --path . --script res://tools/build_game.gd
```

## Licença

O código está sob a [licença MIT](LICENSE). A arte é dos packs
[New Platformer Pack](https://kenney.nl/assets/new-platformer-pack) e
[UI Pack](https://kenney.nl/assets/ui-pack) da Kenney, em domínio público (CC0).
