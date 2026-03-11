extends Node2D

## Monster — Represents the current dungeon enemy.
## Manages HP, attack power, and communicates with GameManager.
## Attach to monster.tscn. Export variables let you configure each monster in the Inspector.


# ══════════════════════════════════════════════════════════════════════════════
# STATS  (configurable per monster in the Inspector or via data files)
# ══════════════════════════════════════════════════════════════════════════════

@export var monster_name: String = "Slime King"
@export var hp: int = 30
@export var attack: int = 3

## Stored at init so the HP bar can display progress even as hp decreases.
var max_hp: int


# ══════════════════════════════════════════════════════════════════════════════
# NODE REFERENCES
# ══════════════════════════════════════════════════════════════════════════════

@onready var name_label: Label       = $NameLabel
@onready var hp_bar: ProgressBar     = $HPBar


# ══════════════════════════════════════════════════════════════════════════════
# SIGNALS
# ══════════════════════════════════════════════════════════════════════════════

## Emitted whenever HP changes. Connect to the monster HP bar in the UI.
signal hp_changed(new_hp: int)

## Emitted when HP reaches 0. Connected to GameManager.on_monster_defeated().
signal defeated()


# ══════════════════════════════════════════════════════════════════════════════
# LIFECYCLE
# ══════════════════════════════════════════════════════════════════════════════

func _ready() -> void:
	max_hp = hp

	# Update UI nodes with initial values.
	if name_label:
		name_label.text = monster_name
	if hp_bar:
		hp_bar.max_value = max_hp
		hp_bar.value     = max_hp

	# Register with GameManager so it can forward merge damage here.
	GameManager.monster = self

	# When this monster dies, tell GameManager to advance to the UPGRADE state.
	defeated.connect(GameManager.on_monster_defeated)

	print("[Monster] %s appeared! HP: %d | ATK: %d" % [monster_name, hp, attack])


# ══════════════════════════════════════════════════════════════════════════════
# PUBLIC API
# ══════════════════════════════════════════════════════════════════════════════

## Reduces the monster's HP by `amount`. Called via GameManager.deal_damage().
func take_damage(amount: int) -> void:
	hp = max(0, hp - amount)
	hp_changed.emit(hp)
	if hp_bar:
		hp_bar.value = hp
	print("[Monster] %s took %d damage. HP: %d/%d" % [monster_name, amount, hp, max_hp])
	_play_hit_animation()
	if hp <= 0:
		_on_defeated()


## Deals the monster's attack damage to the player.
## Called by Board._on_turn_ended() after the player's swipe resolves.
func attack_player() -> void:
	print("[Monster] %s attacks the player for %d damage!" % [monster_name, attack])
	GameManager.player_take_damage(attack)
	_play_attack_animation()


# ══════════════════════════════════════════════════════════════════════════════
# PRIVATE
# ══════════════════════════════════════════════════════════════════════════════

func _on_defeated() -> void:
	print("[Monster] %s has been defeated!" % monster_name)
	defeated.emit()
	queue_free()


# ══════════════════════════════════════════════════════════════════════════════
# ANIMATIONS  (placeholder Tweens — replace with sprite/shader effects later)
# ══════════════════════════════════════════════════════════════════════════════

## Brief red flash to indicate the monster was hit.
func _play_hit_animation() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate", Color(1.5, 0.3, 0.3), 0.08)
	tween.tween_property(self, "modulate", Color(1.0, 1.0, 1.0), 0.12)


## Slight lunge toward the player to indicate an attack.
func _play_attack_animation() -> void:
	var original_pos: Vector2 = position
	var lunge_pos: Vector2    = original_pos + Vector2(0.0, 30.0)
	var tween: Tween          = create_tween()
	tween.tween_property(self, "position", lunge_pos,    0.10)
	tween.tween_property(self, "position", original_pos, 0.15)
