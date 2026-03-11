extends Node

## Main — Root scene controller.
## Connects GameManager signals to UI elements and handles scene transitions.


# ══════════════════════════════════════════════════════════════════════════════
# NODE REFERENCES
# ══════════════════════════════════════════════════════════════════════════════

@onready var stage_label: Label       = $UI/StageLabel
@onready var player_hp_label: Label   = $UI/PlayerHPLabel
@onready var game_over_panel          = $UI/GameOverPanel
@onready var upgrade_panel            = $UI/UpgradePanel
@onready var attack_button: Button    = $UI/AttackButton
@onready var board: Node2D            = $Board


# ══════════════════════════════════════════════════════════════════════════════
# LIFECYCLE
# ══════════════════════════════════════════════════════════════════════════════

func _ready() -> void:
	GameManager.player_hp_changed.connect(_on_player_hp_changed)
	GameManager.game_over_triggered.connect(_on_game_over)
	GameManager.monster_defeated.connect(_on_monster_defeated)
	_refresh_ui()
	_update_attack_button()


# ══════════════════════════════════════════════════════════════════════════════
# UI REFRESH
# ══════════════════════════════════════════════════════════════════════════════

func _refresh_ui() -> void:
	stage_label.text     = "Stage %d" % GameManager.current_stage
	player_hp_label.text = "HP: %d / %d" % [GameManager.player_hp, GameManager.player_max_hp]
	game_over_panel.visible = false
	upgrade_panel.visible   = false


# ══════════════════════════════════════════════════════════════════════════════
# SIGNAL HANDLERS — GameManager
# ══════════════════════════════════════════════════════════════════════════════

func _on_player_hp_changed(new_hp: int) -> void:
	player_hp_label.text = "HP: %d / %d" % [new_hp, GameManager.player_max_hp]

func _on_game_over() -> void:
	game_over_panel.visible = true
	_update_attack_button()

func _on_monster_defeated() -> void:
	stage_label.text = "Stage %d" % GameManager.current_stage
	upgrade_panel.visible = true
	_update_attack_button()


# ══════════════════════════════════════════════════════════════════════════════
# BUTTON HANDLERS
# ══════════════════════════════════════════════════════════════════════════════

## Ends the player's free-action phase and triggers the monster's counterattack.
func _on_attack_pressed() -> void:
	if GameManager.current_state != GameManager.GameState.BATTLE:
		return
	board.end_player_turn()


## Shows/hides and enables/disables the ATTACK button based on game state.
func _update_attack_button() -> void:
	attack_button.visible  = (GameManager.current_state == GameManager.GameState.BATTLE)
	attack_button.disabled = board.is_animating


## Restarts the entire game from a clean state.
func _on_restart_pressed() -> void:
	GameManager.player_hp     = GameManager.player_max_hp
	GameManager.current_stage = 1
	GameManager.current_state = GameManager.GameState.BATTLE  # Autoload는 씬 리로드 후에도 유지됨
	get_tree().reload_current_scene()


## Spawns the next monster and resumes battle after the player dismisses the upgrade panel.
func _on_continue_pressed() -> void:
	upgrade_panel.visible = false
	_spawn_next_monster()
	GameManager.resume_battle()
	_update_attack_button()


# ══════════════════════════════════════════════════════════════════════════════
# MONSTER SPAWNING
# ══════════════════════════════════════════════════════════════════════════════

## Removes the old monster and instances a new one with stage-scaled stats.
func _spawn_next_monster() -> void:
	var old_monster = $Monster
	if is_instance_valid(old_monster):
		old_monster.queue_free()

	var monster_scene: PackedScene = load("res://scenes/monster.tscn")
	var new_monster = monster_scene.instantiate()
	new_monster.name          = "Monster"
	new_monster.monster_name  = "Stage %d Beast" % GameManager.current_stage
	new_monster.hp            = 20 + GameManager.current_stage * 10
	new_monster.attack        = 2 + GameManager.current_stage
	add_child(new_monster)
	new_monster.position = Vector2(160.0, 100.0)
