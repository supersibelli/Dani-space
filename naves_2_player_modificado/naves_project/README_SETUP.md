
extends ProgressBar

func update_bar(current_value: float, max_value: float):
	max_value = max_value
	value = current_value

extends ProgressBar

func update_bar(current_value: float, max_value: float):
	max_value = max_value
	value = current_value

extends ProgressBar

func update_bar(current_value: float, max_value: float):
	max_value = max_value
	value = current_value

extends ProgressBar

func update_bar(current_value: float, max_value: float):
	max_value = max_value
	value = current_value

extends ProgressBar

func update_bar(current_value: float, max_value: float):
	max_value = max_value
	value = current_value
# Xenon Legacy - Setup Instructions

I have prepared the core logic for your shmup. Since `.tscn` files are binary/text scene formats that are best created within the Godot Editor, follow these steps to link everything:

## 1. Create the Scenes
Open Godot and create the following scenes:

### Projectile Scene (`scenes/projectile.tscn`)
- **Root**: `Area2D` (Attach `scripts/projectile.gd`)
- **Children**:
  - `Sprite2D`: Use a small rectangle or circle (Placeholder).
  - `CollisionShape2D`: Match the sprite size.
  - `VisibleOnScreenNotifier2D`: Connect the `screen_exited` signal to the script.
- **Signals**: Connect `area_entered` to the script.

### Enemy Scene (`scenes/enemy.tscn`)
- **Root**: `Area2D` (Attach `scripts/enemy.gd`, Add to group "enemies")
- **Children**:
  - `Sprite2D`: Placeholder enemy ship.
  - `CollisionShape2D`: Match the sprite size.
  - `VisibleOnScreenNotifier2D`: Connect the `screen_exited` signal to the script.
- **Signals**: Connect `area_entered` to the script.

### Player Scene (`scenes/player.tscn`)
- **Root**: `Area2D` (Attach `scripts/player.gd`)
- **Children**:
  - `Sprite2D`: Placeholder player ship.
  - `CollisionShape2D`: Match the sprite size.
  - `FireTimer`: Set `Wait Time` to `0.2` and `One Shot` to `On`.
- **Exported Variables**: Drag `projectile.tscn` into the `Projectile Scene` slot in the Inspector.

### World Scene (`scenes/world.tscn`)
- **Root**: `Node2D` (Attach `scripts/world.gd`)
- **Children**:
  - `Player`: Instance of `player.tscn`.
  - `SpawnTimer`: Set `Wait Time` to `1.5`, `Autostart` to `Off`. Connect `timeout` signal to script.
  - `CanvasLayer`:
	- `HUD` (Control):
	  - `ScoreLabel` (Label): Set text to "Score: 0".
- **Exported Variables**: Drag `enemy.tscn` into the `Enemy Scene` slot.

## 2. Run the Game
Press **F5** to run the project. You can move with arrows/WASD and shoot with Space.
