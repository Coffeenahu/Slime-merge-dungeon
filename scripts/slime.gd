class_name Slime
extends Node2D

## Slime — Represents a single slime tile on the 4×4 board.
## Stores the slime's level, tracks its grid position, and handles its own visuals.
## Attach to slime.tscn. The scene must have a child Label node named "Label".


# ══════════════════════════════════════════════════════════════════════════════
# DATA
# ══════════════════════════════════════════════════════════════════════════════

## Current merge level (starts at 1). Increases by 1 on each merge.
var level: int = 1

## The slime's current position on the grid (col, row).
var grid_position: Vector2i = Vector2i.ZERO

## Visual state flags — only one should be true at a time.
var is_dragging: bool   = false
var is_highlighted: bool = false


# ══════════════════════════════════════════════════════════════════════════════
# NODE REFERENCES
# ══════════════════════════════════════════════════════════════════════════════

## Displays the numeric level on top of the slime sprite.
## This Label must exist as a direct child of the slime scene.
@onready var label: Label = $Label


# ══════════════════════════════════════════════════════════════════════════════
# LIFECYCLE
# ══════════════════════════════════════════════════════════════════════════════

func _ready() -> void:
	update_visual()


# ══════════════════════════════════════════════════════════════════════════════
# PUBLIC API
# ══════════════════════════════════════════════════════════════════════════════

## Sets the slime's level and refreshes its appearance.
func set_level(new_level: int) -> void:
	level = new_level
	update_visual()
	_play_merge_animation()


## Called when the player starts/stops dragging this slime.
## While dragging: semi-transparent, slightly enlarged, rendered on top.
func set_drag_state(dragging: bool) -> void:
	is_dragging = dragging
	if dragging:
		modulate.a = 0.72
		scale      = Vector2(1.12, 1.12)
		z_index    = 10
	else:
		modulate.a = 1.0
		scale      = Vector2(1.0, 1.0)
		z_index    = 0
		update_visual()


## Highlights this slime as a valid merge target (same level as the dragged slime).
## Dims it if it is not a valid target.
func set_highlight(on: bool) -> void:
	is_highlighted = on
	if on:
		modulate = _level_to_color(level).lightened(0.40)
		modulate.a = 1.0
	else:
		update_visual()


## Updates the label text and tint color to reflect the current level.
func update_visual() -> void:
	if label == null:
		return
	label.text = str(level)
	modulate   = _level_to_color(level)


# ══════════════════════════════════════════════════════════════════════════════
# VISUALS
# ══════════════════════════════════════════════════════════════════════════════

## Maps a level to a distinct colour, following a green-to-red ramp.
func _level_to_color(lv: int) -> Color:
	match lv:
		1: return Color(0.80, 0.97, 0.80)  ## Pale green
		2: return Color(0.50, 0.90, 0.50)  ## Green
		3: return Color(0.30, 0.82, 0.30)  ## Medium green
		4: return Color(0.20, 0.70, 0.60)  ## Teal
		5: return Color(0.10, 0.60, 0.90)  ## Blue
		6: return Color(0.50, 0.30, 0.90)  ## Purple
		7: return Color(0.90, 0.50, 0.10)  ## Orange
		_: return Color(0.95, 0.25, 0.25)  ## Red (level 8+)


## Plays a quick pop (scale up → back to normal) to emphasise a merge event.
func _play_merge_animation() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.3, 1.3), 0.08)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.08)
