extends Node

## GameManager — Autoload Singleton
## Central coordinator for game state, player stats, and cross-system communication.
## Add this script as an Autoload named "GameManager" in Project Settings.


# ══════════════════════════════════════════════════════════════════════════════
# GAME STATE
# ══════════════════════════════════════════════════════════════════════════════

enum GameState {
	MAIN_MENU,  ## Title screen before the game starts.
	BATTLE,     ## Active gameplay: player swipes, monster attacks.
	UPGRADE,    ## Monster defeated — player chooses an upgrade.
	GAME_OVER,  ## Player HP reached 0 or board is deadlocked.
}

var current_state: GameState = GameState.BATTLE


# ══════════════════════════════════════════════════════════════════════════════
# PLAYER STATS
# ══════════════════════════════════════════════════════════════════════════════

var player_hp: int = 100
var player_max_hp: int = 100
var current_stage: int = 1


# ══════════════════════════════════════════════════════════════════════════════
# NODE REFERENCES
# ══════════════════════════════════════════════════════════════════════════════

## Holds a reference to the active Monster node.
## Set automatically by Monster.gd when it enters the scene.
var monster: Node = null


# ══════════════════════════════════════════════════════════════════════════════
# SIGNALS
# ══════════════════════════════════════════════════════════════════════════════

## Fired whenever the player's HP changes. Connect to update HP bar UI.
signal player_hp_changed(new_hp: int)

## Fired when the current monster is defeated. Connect to show upgrade panel.
signal monster_defeated()

## Fired when the game ends. Connect to show game-over screen.
signal game_over_triggered()


# ══════════════════════════════════════════════════════════════════════════════
# LIFECYCLE
# ══════════════════════════════════════════════════════════════════════════════

func _ready() -> void:
	print("[GameManager] Ready. Player HP: %d/%d | Stage: %d" % [player_hp, player_max_hp, current_stage])


# ══════════════════════════════════════════════════════════════════════════════
# PUBLIC API — Called by Board
# ══════════════════════════════════════════════════════════════════════════════

## Forwards merge damage to the current monster.
## Called via signal from Board when two slimes merge.
func deal_damage(amount: int) -> void:
	if current_state != GameState.BATTLE:
		return
	if monster == null:
		push_warning("[GameManager] deal_damage called but no monster is registered.")
		return
	print("[GameManager] Merge dealt %d damage to %s." % [amount, monster.monster_name])
	monster.take_damage(amount)


# ══════════════════════════════════════════════════════════════════════════════
# PUBLIC API — Called by Monster
# ══════════════════════════════════════════════════════════════════════════════

## Reduces player HP by the given amount and checks for game over.
## Called by Monster.attack_player().
func player_take_damage(amount: int) -> void:
	if current_state != GameState.BATTLE:
		return
	player_hp = max(0, player_hp - amount)
	player_hp_changed.emit(player_hp)
	print("[GameManager] Player took %d damage. HP: %d/%d" % [amount, player_hp, player_max_hp])
	if player_hp <= 0:
		trigger_game_over()


## Called when a monster is defeated. Advances the stage and triggers upgrade phase.
## Connected to Monster's `defeated` signal inside Monster._ready().
func on_monster_defeated() -> void:
	current_state = GameState.UPGRADE
	current_stage += 1
	monster = null  # Clear reference; next monster will register itself.
	monster_defeated.emit()
	print("[GameManager] Monster defeated! Now at stage %d." % current_stage)


# ══════════════════════════════════════════════════════════════════════════════
# GAME OVER
# ══════════════════════════════════════════════════════════════════════════════

## Transitions the game to GAME_OVER state and fires the corresponding signal.
## Called when player HP reaches 0 or the board deadlocks.
func trigger_game_over() -> void:
	if current_state == GameState.GAME_OVER:
		return  # Prevent double-triggering.
	current_state = GameState.GAME_OVER
	game_over_triggered.emit()
	print("[GameManager] ── GAME OVER ──")


# ══════════════════════════════════════════════════════════════════════════════
# UPGRADE HELPERS  (expand in Phase 3)
# ══════════════════════════════════════════════════════════════════════════════

## Restores some player HP (used by healing upgrade).
func heal_player(amount: int) -> void:
	player_hp = min(player_max_hp, player_hp + amount)
	player_hp_changed.emit(player_hp)
	print("[GameManager] Player healed %d HP. HP: %d/%d" % [amount, player_hp, player_max_hp])

## Call when the player confirms an upgrade and battle should resume.
func resume_battle() -> void:
	current_state = GameState.BATTLE
	print("[GameManager] Battle resumed.")
