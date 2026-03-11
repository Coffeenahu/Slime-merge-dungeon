class_name Generator
extends Node2D

## Generator — Slime Egg generator tile fixed at board position [0,0].
## Tap to spend a charge and drop a Lv1 slime into an adjacent empty cell.
## Recharges by 1 after each player turn (ATTACK button).


# ══════════════════════════════════════════════════════════════════════════════
# CONFIGURATION
# ══════════════════════════════════════════════════════════════════════════════

const MAX_CHARGES: int = 3

@export var cell_size: int = 120  ## Must match Board.CELL_SIZE.


# ══════════════════════════════════════════════════════════════════════════════
# STATE
# ══════════════════════════════════════════════════════════════════════════════

var charges: int = MAX_CHARGES
var grid_position: Vector2i = Vector2i(0, 0)  ## Always fixed at [0,0].


# ══════════════════════════════════════════════════════════════════════════════
# NODE REFERENCES
# ══════════════════════════════════════════════════════════════════════════════

@onready var charge_label: Label = $ChargeLabel
@onready var bg: ColorRect       = $Background


# ══════════════════════════════════════════════════════════════════════════════
# SIGNALS
# ══════════════════════════════════════════════════════════════════════════════

## Emitted when the player taps the generator with charges remaining.
## Board listens to this and drops a Lv1 slime in an adjacent empty cell.
signal tapped(grid_pos: Vector2i)


# ══════════════════════════════════════════════════════════════════════════════
# LIFECYCLE
# ══════════════════════════════════════════════════════════════════════════════

func _ready() -> void:
	update_visual()


# ══════════════════════════════════════════════════════════════════════════════
# PUBLIC API
# ══════════════════════════════════════════════════════════════════════════════

## Called by Board when the player taps the generator cell.
## Spends 1 charge and emits tapped if available.
func tap() -> void:
	if charges <= 0:
		return
	charges -= 1
	update_visual()
	tapped.emit(grid_position)


## Called by Board.end_player_turn() to restore 1 charge per turn.
func recharge(amount: int = 1) -> void:
	charges = min(MAX_CHARGES, charges + amount)
	update_visual()


# ══════════════════════════════════════════════════════════════════════════════
# VISUALS
# ══════════════════════════════════════════════════════════════════════════════

func update_visual() -> void:
	if charge_label == null:
		return

	charge_label.text = "x%d" % charges

	# Dim when depleted.
	if charges == 0:
		modulate = Color(0.45, 0.45, 0.45, 1.0)
	else:
		modulate = Color.WHITE
