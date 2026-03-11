extends Node2D

## Board — Manages the 4x4 slime grid.
## Handles spawning, swipe input (touch + keyboard), movement, and 2048-style merging.
## Attach to the Board node in board.tscn.


# ══════════════════════════════════════════════════════════════════════════════
# CONFIGURATION
# ══════════════════════════════════════════════════════════════════════════════

const GRID_SIZE: int = 4       ## Number of cells per row/column.
const CELL_SIZE: int = 120     ## Pixel size of each cell. Adjust to fit your scene layout.

## Drag this to the Slime scene (slime.tscn) in the Inspector.
@export var slime_scene: PackedScene


# ══════════════════════════════════════════════════════════════════════════════
# STATE
# ══════════════════════════════════════════════════════════════════════════════

## The 4×4 grid. Each cell is either null or a Slime node reference.
## Access: board[row][col]  (row 0 = top, col 0 = left)
var board: Array = []

## Guards against input during animations or state transitions.
var is_processing: bool = false


# ══════════════════════════════════════════════════════════════════════════════
# TOUCH INPUT
# ══════════════════════════════════════════════════════════════════════════════

var _touch_start: Vector2 = Vector2.ZERO
const SWIPE_THRESHOLD: float = 40.0  ## Minimum drag distance (px) to register a swipe.


# ══════════════════════════════════════════════════════════════════════════════
# SIGNALS
# ══════════════════════════════════════════════════════════════════════════════

## Emitted when two slimes merge. Carries the new merged level (= damage dealt).
signal slime_merged(level: int)

## Emitted after movement, merges, and new slime spawn are complete.
## Monster.attack_player() is triggered by this signal.
signal turn_ended()


# ══════════════════════════════════════════════════════════════════════════════
# LIFECYCLE
# ══════════════════════════════════════════════════════════════════════════════

func _ready() -> void:
	# Forward merge damage to the monster via GameManager.
	slime_merged.connect(GameManager.deal_damage)

	# After each player turn, trigger the monster's counterattack.
	turn_ended.connect(_on_turn_ended)

	initialize_board()

	# Start with two slimes on the board.
	spawn_random_slime()
	spawn_random_slime()


# ══════════════════════════════════════════════════════════════════════════════
# INITIALIZATION
# ══════════════════════════════════════════════════════════════════════════════

## Resets the board array to a clean 4×4 grid of nulls and removes old slime nodes.
func initialize_board() -> void:
	for child in get_children():
		if child is Slime:
			child.queue_free()

	board = []
	for _row in range(GRID_SIZE):
		var row: Array = []
		for _col in range(GRID_SIZE):
			row.append(null)
		board.append(row)

	print("[Board] Initialized empty %dx%d grid." % [GRID_SIZE, GRID_SIZE])


# ══════════════════════════════════════════════════════════════════════════════
# SPAWNING
# ══════════════════════════════════════════════════════════════════════════════

## Returns all [col, row] grid positions that currently have no slime.
func get_empty_cells() -> Array:
	var empty: Array = []
	for row in range(GRID_SIZE):
		for col in range(GRID_SIZE):
			if board[row][col] == null:
				empty.append(Vector2i(col, row))
	return empty


## Instantiates a Slime of the given level and places it at grid_pos.
func spawn_slime(level: int, grid_pos: Vector2i) -> void:
	if slime_scene == null:
		push_error("[Board] slime_scene is not set! Assign it in the Inspector.")
		return

	var slime: Slime = slime_scene.instantiate()
	add_child(slime)
	slime.set_level(level)
	slime.grid_position = grid_pos
	slime.position = _grid_to_world(grid_pos)
	board[grid_pos.y][grid_pos.x] = slime


## Spawns a Lv.1 (90%) or Lv.2 (10%) slime on a random empty cell.
func spawn_random_slime() -> void:
	var empty_cells: Array = get_empty_cells()
	if empty_cells.is_empty():
		print("[Board] No empty cells — cannot spawn a slime.")
		return

	var pos: Vector2i = empty_cells.pick_random()
	var level: int    = 2 if randf() < 0.10 else 1
	spawn_slime(level, pos)


# ══════════════════════════════════════════════════════════════════════════════
# INPUT
# ══════════════════════════════════════════════════════════════════════════════

func _input(event: InputEvent) -> void:
	# Block input when the game is not in BATTLE state or is mid-animation.
	if is_processing:
		return
	if GameManager.current_state != GameManager.GameState.BATTLE:
		return

	# ── Mobile / Touch ──────────────────────────────────────────────────────
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_start = event.position          # Record swipe start.
		else:
			var delta: Vector2 = event.position - _touch_start
			if delta.length() >= SWIPE_THRESHOLD:
				handle_swipe(_delta_to_direction(delta))

	# ── Keyboard fallback for desktop testing ────────────────────────────────
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT:  handle_swipe("left")
			KEY_RIGHT: handle_swipe("right")
			KEY_UP:    handle_swipe("up")
			KEY_DOWN:  handle_swipe("down")


## Converts a swipe delta vector to one of four direction strings.
func _delta_to_direction(delta: Vector2) -> String:
	if abs(delta.x) >= abs(delta.y):
		return "left" if delta.x < 0.0 else "right"
	else:
		return "up" if delta.y < 0.0 else "down"


# ══════════════════════════════════════════════════════════════════════════════
# CORE MOVEMENT
# ══════════════════════════════════════════════════════════════════════════════

## Main entry point for a swipe action.
## If the board actually changes, spawns a new slime and starts tween movement.
## turn_ended is emitted by _sync_positions() after all tweens complete.
func handle_swipe(direction: String) -> void:
	var before: Array = _board_snapshot()

	_move_and_merge(direction)

	var after: Array = _board_snapshot()
	if before != after:
		spawn_random_slime()
		_sync_positions()


## Dispatches movement to the correct row/column processor.
func _move_and_merge(direction: String) -> void:
	match direction:
		"left":  _process_rows(false)   # Slide toward column 0.
		"right": _process_rows(true)    # Slide toward column 3.
		"up":    _process_cols(false)   # Slide toward row 0.
		"down":  _process_cols(true)    # Slide toward row 3.


## Applies the slide algorithm to every row.
## reversed=true means slimes slide right (process from right side first).
func _process_rows(reversed: bool) -> void:
	for row in range(GRID_SIZE):
		var cells: Array = []
		for col in range(GRID_SIZE):
			cells.append(board[row][col])

		if reversed:
			cells.reverse()

		cells = _slide(cells)

		if reversed:
			cells.reverse()

		for col in range(GRID_SIZE):
			board[row][col] = cells[col]


## Applies the slide algorithm to every column.
## reversed=true means slimes slide downward.
func _process_cols(reversed: bool) -> void:
	for col in range(GRID_SIZE):
		var cells: Array = []
		for row in range(GRID_SIZE):
			cells.append(board[row][col])

		if reversed:
			cells.reverse()

		cells = _slide(cells)

		if reversed:
			cells.reverse()

		for row in range(GRID_SIZE):
			board[row][col] = cells[row]


## Core 2048 slide algorithm on a 1D array of Slime nodes (or null).
##
## Steps:
##   1. Compact — remove nulls, pack slimes to the front.
##   2. Merge   — adjacent same-level pairs combine; right slime is freed.
##   3. Pad     — append nulls to restore array length to GRID_SIZE.
func _slide(cells: Array) -> Array:
	# ── Step 1: Compact ──────────────────────────────────────────────────────
	var slimes: Array = cells.filter(func(c): return c != null)

	# ── Step 2: Merge ────────────────────────────────────────────────────────
	var i: int = 0
	while i < slimes.size() - 1:
		if slimes[i].level == slimes[i + 1].level:
			var merged_level: int = slimes[i].level + 1
			slimes[i].set_level(merged_level)
			slimes[i + 1].queue_free()
			slimes.remove_at(i + 1)
			slime_merged.emit(merged_level)  # Signal → GameManager.deal_damage()
		i += 1

	# ── Step 3: Pad ──────────────────────────────────────────────────────────
	while slimes.size() < GRID_SIZE:
		slimes.append(null)

	return slimes


# ══════════════════════════════════════════════════════════════════════════════
# HELPERS
# ══════════════════════════════════════════════════════════════════════════════

## Animates each slime to its correct grid position using Tweens.
## Blocks input during animation (is_processing = true).
## Emits turn_ended after all tweens finish.
## Uses `await` to reliably wait for animation completion
## (GDScript closures do not share primitive int by reference).
func _sync_positions() -> void:
	is_processing = true

	# Update grid positions and launch position tweens.
	for row in range(GRID_SIZE):
		for col in range(GRID_SIZE):
			var slime = board[row][col]
			if slime != null:
				slime.grid_position = Vector2i(col, row)
				var tween: Tween = create_tween()
				tween.tween_property(slime, "position", _grid_to_world(slime.grid_position), 0.1)

	# Wait for the tween duration + a small buffer, then resume.
	await get_tree().create_timer(0.12).timeout
	is_processing = false
	turn_ended.emit()


## Converts grid coordinates to a world pixel position.
## Adjust the offset (Vector2(0, 0)) if the board is not at the scene origin.
func _grid_to_world(grid_pos: Vector2i) -> Vector2:
	return Vector2(grid_pos.x * CELL_SIZE, grid_pos.y * CELL_SIZE)


## Returns a flat snapshot of the board as level integers (0 = empty).
## Used to detect whether a swipe actually changed anything.
func _board_snapshot() -> Array:
	var snapshot: Array = []
	for row in range(GRID_SIZE):
		for col in range(GRID_SIZE):
			var cell = board[row][col]
			snapshot.append(cell.level if cell != null else 0)
	return snapshot


# ══════════════════════════════════════════════════════════════════════════════
# TURN LOGIC
# ══════════════════════════════════════════════════════════════════════════════

## Called after every player turn.
## Triggers the monster's counterattack, then checks for deadlock.
func _on_turn_ended() -> void:
	# Monster attacks the player.
	if GameManager.monster != null:
		GameManager.monster.attack_player()

	# Check if the board is deadlocked (full with no possible merges).
	if _is_deadlocked():
		print("[Board] Deadlock — no moves available. Game Over.")
		GameManager.trigger_game_over()


## Returns true when the board is completely full AND no adjacent merge is possible.
## In that case, the player has no valid moves left.
func _is_deadlocked() -> bool:
	if not get_empty_cells().is_empty():
		return false  # There are still empty cells — not deadlocked.

	# Scan for any adjacent pair of same-level slimes (horizontal or vertical).
	for row in range(GRID_SIZE):
		for col in range(GRID_SIZE):
			var level: int = board[row][col].level
			if col + 1 < GRID_SIZE and board[row][col + 1].level == level:
				return false
			if row + 1 < GRID_SIZE and board[row + 1][col].level == level:
				return false

	return true  # Board is full and no merges are possible.
