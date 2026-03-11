extends Node2D

## Board — Manages the 4x4 slime grid.
## Merge Beach style: drag slimes to merge, tap generator to create new ones,
## press ATTACK to end the player turn and trigger the monster's counterattack.


# ══════════════════════════════════════════════════════════════════════════════
# CONFIGURATION
# ══════════════════════════════════════════════════════════════════════════════

const GRID_SIZE: int = 4
const CELL_SIZE: int = 120

@export var slime_scene:     PackedScene
@export var generator_scene: PackedScene


# ══════════════════════════════════════════════════════════════════════════════
# STATE
# ══════════════════════════════════════════════════════════════════════════════

## The 4×4 grid. board[row][col] is either null or a Slime node.
## board[0][0] is always null — that cell is occupied by the Generator node.
var board: Array = []

## Reference to the Generator node placed at [0,0].
var generator: Generator = null

## Grid position reserved for the generator (always [0,0]).
const GENERATOR_POS: Vector2i = Vector2i(0, 0)

## Guards against input during animations.
var is_animating: bool = false


# ══════════════════════════════════════════════════════════════════════════════
# DRAG STATE
# ══════════════════════════════════════════════════════════════════════════════

var dragging_slime:   Slime     = null
var drag_origin:      Vector2i  = Vector2i(-1, -1)
var drag_offset:      Vector2   = Vector2.ZERO  ## Cursor-to-slime-centre offset.


# ══════════════════════════════════════════════════════════════════════════════
# SIGNALS
# ══════════════════════════════════════════════════════════════════════════════

## Emitted whenever two slimes merge. Carries the resulting level = damage dealt.
signal slime_merged(level: int)


# ══════════════════════════════════════════════════════════════════════════════
# LIFECYCLE
# ══════════════════════════════════════════════════════════════════════════════

func _ready() -> void:
	slime_merged.connect(GameManager.deal_damage)
	initialize_board()
	_spawn_generator()

	# Start with three Lv1 slimes (generator occupies [0,0]).
	spawn_random_slime()
	spawn_random_slime()
	spawn_random_slime()


# ══════════════════════════════════════════════════════════════════════════════
# INITIALIZATION
# ══════════════════════════════════════════════════════════════════════════════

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

	dragging_slime = null
	print("[Board] Initialized empty %dx%d grid." % [GRID_SIZE, GRID_SIZE])


func _spawn_generator() -> void:
	if generator_scene == null:
		push_error("[Board] generator_scene is not set! Assign it in the Inspector.")
		return

	if generator != null:
		generator.queue_free()

	generator = generator_scene.instantiate()
	add_child(generator)
	generator.grid_position = GENERATOR_POS
	generator.position      = _grid_to_world(GENERATOR_POS)
	generator.tapped.connect(_on_generator_tapped)
	# board[0][0] stays null — we treat GENERATOR_POS as permanently occupied.


# ══════════════════════════════════════════════════════════════════════════════
# SPAWNING
# ══════════════════════════════════════════════════════════════════════════════

## Returns all empty grid positions, excluding the generator cell.
func get_empty_cells() -> Array:
	var empty: Array = []
	for row in range(GRID_SIZE):
		for col in range(GRID_SIZE):
			var pos := Vector2i(col, row)
			if pos == GENERATOR_POS:
				continue
			if board[row][col] == null:
				empty.append(pos)
	return empty


## Returns adjacent empty cells around a given grid position.
func _get_adjacent_empty(from: Vector2i) -> Vector2i:
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for d: Vector2i in dirs:
		var p: Vector2i = from + d
		if _is_valid_grid_pos(p) and p != GENERATOR_POS and board[p.y][p.x] == null:
			return p
	return Vector2i(-1, -1)  # No adjacent empty cell found.


func spawn_slime(level: int, grid_pos: Vector2i) -> void:
	if slime_scene == null:
		push_error("[Board] slime_scene is not set!")
		return

	var slime: Slime = slime_scene.instantiate()
	add_child(slime)
	slime.set_level(level)
	slime.grid_position = grid_pos
	slime.position      = _grid_to_world(grid_pos)
	board[grid_pos.y][grid_pos.x] = slime


func spawn_random_slime() -> void:
	var empty := get_empty_cells()
	if empty.is_empty():
		return
	var pos:   Vector2i = empty.pick_random()
	var level: int      = 2 if randf() < 0.10 else 1
	spawn_slime(level, pos)


# ══════════════════════════════════════════════════════════════════════════════
# GENERATOR
# ══════════════════════════════════════════════════════════════════════════════

func _on_generator_tapped(_pos: Vector2i) -> void:
	# Find an adjacent empty cell first; fall back to any empty cell.
	var target := _get_adjacent_empty(GENERATOR_POS)
	if target == Vector2i(-1, -1):
		var empty := get_empty_cells()
		if empty.is_empty():
			# Board is full — refund the charge.
			generator.recharge(1)
			return
		target = empty.pick_random()

	spawn_slime(1, target)


# ══════════════════════════════════════════════════════════════════════════════
# INPUT
# ══════════════════════════════════════════════════════════════════════════════

func _input(event: InputEvent) -> void:
	if GameManager.current_state != GameManager.GameState.BATTLE:
		return

	var local_pos: Vector2
	var has_pos: bool = false

	# ── Resolve position from event ───────────────────────────────────────────
	if event is InputEventMouseButton:
		local_pos = event.position - global_position
		has_pos   = true

		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if not is_animating:
				_handle_press(local_pos)
		elif not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if dragging_slime != null:
				_handle_release(local_pos)

	elif event is InputEventMouseMotion:
		if dragging_slime != null:
			local_pos = event.position - global_position
			has_pos   = true
			_handle_motion(local_pos)

	elif event is InputEventScreenTouch:
		local_pos = event.position - global_position
		has_pos   = true

		if event.pressed:
			if not is_animating:
				_handle_press(local_pos)
		else:
			if dragging_slime != null:
				_handle_release(local_pos)

	elif event is InputEventScreenDrag:
		if dragging_slime != null:
			local_pos = event.position - global_position
			has_pos   = true
			_handle_motion(local_pos)

	if not has_pos:
		pass  # Event type not relevant.


# ══════════════════════════════════════════════════════════════════════════════
# DRAG HANDLERS
# ══════════════════════════════════════════════════════════════════════════════

func _handle_press(local_pos: Vector2) -> void:
	var grid_pos := _world_to_grid(local_pos)
	if not _is_valid_grid_pos(grid_pos):
		return

	# Tap the generator.
	if grid_pos == GENERATOR_POS:
		generator.tap()
		return

	# Start dragging a slime.
	var slime: Slime = board[grid_pos.y][grid_pos.x]
	if slime == null:
		return

	dragging_slime = slime
	drag_origin    = grid_pos
	drag_offset    = local_pos - slime.position
	slime.set_drag_state(true)
	board[grid_pos.y][grid_pos.x] = null  # Temporarily vacate the cell.
	_highlight_merge_targets(slime.level)


func _handle_motion(local_pos: Vector2) -> void:
	dragging_slime.position = local_pos - drag_offset


func _handle_release(local_pos: Vector2) -> void:
	var drop_grid := _world_to_grid(local_pos)
	_end_drag(drop_grid)


func _end_drag(drop_grid: Vector2i) -> void:
	var slime  := dragging_slime
	var origin := drag_origin
	dragging_slime = null
	_clear_highlights()

	# Invalid drop: out of bounds or generator cell → return to origin.
	if not _is_valid_grid_pos(drop_grid) or drop_grid == GENERATOR_POS:
		_return_to_origin(slime, origin)
		return

	var target: Slime = board[drop_grid.y][drop_grid.x]

	if target == null:
		# Drop on empty cell → move slime there.
		_move_slime(slime, drop_grid)
	elif target.level == slime.level:
		# Drop on same-level slime → merge.
		_do_merge(slime, target, drop_grid)
	else:
		# Drop on different-level slime → cancel.
		_return_to_origin(slime, origin)


# ══════════════════════════════════════════════════════════════════════════════
# SLIME ACTIONS
# ══════════════════════════════════════════════════════════════════════════════

## Moves a slime (already removed from grid) to an empty target cell.
func _move_slime(slime: Slime, to: Vector2i) -> void:
	board[to.y][to.x]  = slime
	slime.grid_position = to
	slime.set_drag_state(false)
	var tween := create_tween()
	tween.tween_property(slime, "position", _grid_to_world(to), 0.08)


## Snaps a dragged slime back to its original grid cell.
func _return_to_origin(slime: Slime, origin: Vector2i) -> void:
	board[origin.y][origin.x] = slime
	slime.grid_position        = origin
	slime.set_drag_state(false)
	var tween := create_tween()
	tween.tween_property(slime, "position", _grid_to_world(origin), 0.08)


## Merges `mover` (already removed from grid) onto `target`.
## Target is freed; mover levels up in target's cell.
func _do_merge(mover: Slime, target: Slime, to: Vector2i) -> void:
	is_animating = true
	board[to.y][to.x] = null  # Clear target cell during animation.

	var tween := create_tween()
	tween.tween_property(mover, "position", _grid_to_world(to), 0.10)
	await tween.finished

	target.queue_free()
	var new_level: int = mover.level + 1
	mover.set_level(new_level)
	mover.grid_position   = to
	board[to.y][to.x]     = mover
	mover.set_drag_state(false)

	slime_merged.emit(new_level)  # → GameManager.deal_damage()
	is_animating = false
	# ※ No turn_ended here — player ends the turn manually via ATTACK button.


# ══════════════════════════════════════════════════════════════════════════════
# TURN MANAGEMENT  (called by Main via ATTACK button)
# ══════════════════════════════════════════════════════════════════════════════

## Ends the player's free-action phase:
## 1. Monster counterattacks.
## 2. Generator recharges by 1.
## 3. Deadlock check.
func end_player_turn() -> void:
	if is_animating:
		return

	is_animating = true

	# Monster counterattack.
	if GameManager.monster != null:
		GameManager.monster.attack_player()

	# Recharge generator.
	generator.recharge(1)

	# Deadlock check.
	if _is_deadlocked():
		print("[Board] Deadlock — no moves available. Game Over.")
		GameManager.trigger_game_over()

	is_animating = false


# ══════════════════════════════════════════════════════════════════════════════
# HIGHLIGHT HELPERS
# ══════════════════════════════════════════════════════════════════════════════

func _highlight_merge_targets(drag_level: int) -> void:
	for row in range(GRID_SIZE):
		for col in range(GRID_SIZE):
			var s: Slime = board[row][col]
			if s == null:
				continue
			s.set_highlight(s.level == drag_level)


func _clear_highlights() -> void:
	for row in range(GRID_SIZE):
		for col in range(GRID_SIZE):
			var s: Slime = board[row][col]
			if s != null:
				s.set_highlight(false)


# ══════════════════════════════════════════════════════════════════════════════
# DEADLOCK
# ══════════════════════════════════════════════════════════════════════════════

## Deadlock = board full AND generator empty AND no same-level pair exists.
func _is_deadlocked() -> bool:
	if not get_empty_cells().is_empty():
		return false
	if generator.charges > 0:
		return false

	# Check for any duplicate level on the board.
	var seen: Array = []
	for row in range(GRID_SIZE):
		for col in range(GRID_SIZE):
			var pos := Vector2i(col, row)
			if pos == GENERATOR_POS:
				continue
			var lv: int = board[row][col].level
			if lv in seen:
				return false
			seen.append(lv)

	return true


# ══════════════════════════════════════════════════════════════════════════════
# HELPERS
# ══════════════════════════════════════════════════════════════════════════════

func _grid_to_world(grid_pos: Vector2i) -> Vector2:
	return Vector2(grid_pos.x * CELL_SIZE, grid_pos.y * CELL_SIZE)


func _world_to_grid(local_pos: Vector2) -> Vector2i:
	return Vector2i(int(local_pos.x / CELL_SIZE), int(local_pos.y / CELL_SIZE))


func _is_valid_grid_pos(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < GRID_SIZE and pos.y >= 0 and pos.y < GRID_SIZE
