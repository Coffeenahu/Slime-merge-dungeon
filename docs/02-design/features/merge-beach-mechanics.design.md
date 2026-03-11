# Design: Merge Beach 방식 메카닉 전환

> Version: 1.0.0 | Created: 2026-03-11 | Status: Draft
> Plan: `docs/01-plan/features/merge-beach-mechanics.plan.md`

---

## 1. 변경 범위 개요

| 파일 | 변경 유형 | 주요 내용 |
| :--- | :---: | :--- |
| `scripts/board.gd` | 수정 | 드래그 입력, 생성기 관리, 새 턴 구조 |
| `scripts/slime.gd` | 수정 | 드래그 시각 상태 추가 |
| `scripts/generator.gd` | 신규 | 생성기 로직 |
| `scripts/main.gd` | 수정 | ATTACK 버튼 연결 |
| `scenes/generator.tscn` | 신규 | 생성기 씬 |
| `scenes/main.tscn` | 수정 | ATTACK 버튼 UI 추가 |

---

## 2. 생성기(Generator) 시스템

### 2.1 씬 구조 (generator.tscn)

```
Generator (Node2D)
├── Background (ColorRect)   # 120×120, 색상으로 구분
├── EggIcon (Label)          # "🥚" 아이콘 표시
└── ChargeLabel (Label)      # "x3" 충전량 표시
```

### 2.2 generator.gd 핵심 설계

```gdscript
class_name Generator
extends Node2D

const MAX_CHARGES: int = 3
var charges: int = MAX_CHARGES
var grid_position: Vector2i = Vector2i(0, 0)  # 보드 [0,0] 고정

signal tapped(grid_pos: Vector2i)  # Board가 수신하여 슬라임 드롭 처리

func tap() -> void:
    if charges <= 0:
        return  # 충전량 없음 → 무시
    charges -= 1
    update_visual()
    tapped.emit(grid_position)

func recharge(amount: int = 1) -> void:
    charges = min(MAX_CHARGES, charges + amount)
    update_visual()

func update_visual() -> void:
    charge_label.text = "x%d" % charges
    # 충전량 0이면 어둡게
    modulate = Color(0.5, 0.5, 0.5) if charges == 0 else Color.WHITE
```

### 2.3 Board에서 생성기 관리

```gdscript
# board.gd 추가 변수
var generator: Generator = null

func _ready():
    # 생성기 스폰 및 [0,0] 고정 배치
    generator = generator_scene.instantiate()
    add_child(generator)
    generator.grid_position = Vector2i(0, 0)
    generator.position = _grid_to_world(Vector2i(0, 0))
    generator.tapped.connect(_on_generator_tapped)
    # board[0][0]는 null 유지 (생성기 칸임을 별도 플래그로 관리)
    generator_pos = Vector2i(0, 0)

# 생성기 탭 처리
func _on_generator_tapped(_pos: Vector2i) -> void:
    # 생성기 인접 칸에 Lv1 슬라임 드롭 (또는 임의 빈 칸)
    var adjacent = _get_adjacent_empty(generator_pos)
    if adjacent != Vector2i(-1, -1):
        spawn_slime(1, adjacent)
    # 보드에 빈 칸이 아예 없으면 충전 낭비 방지는 Generator.tap()에서 처리
```

### 2.4 생성기 클릭 감지

- 생성기는 일반 슬라임 클릭 로직과 **별도 처리**
- `_handle_click()` 에서 `grid_pos == generator_pos` 이면 `generator.tap()` 호출
- 생성기 칸은 슬라임 드롭/이동 대상에서 제외 (`_is_generator_cell()` 가드)

---

## 3. 드래그 앤 드롭 시스템

### 3.1 입력 상태 머신

```
[IDLE]
  │ MouseButton / ScreenTouch pressed → 슬라임 셀 확인
  ▼
[DRAGGING]
  │ MouseMotion / ScreenDrag → 슬라임 위치 업데이트
  │ MouseButton / ScreenTouch released → 드롭 대상 판정
  ▼
[IDLE]
```

### 3.2 board.gd 드래그 변수

```gdscript
# 드래그 상태
var dragging_slime: Slime = null
var drag_origin_pos: Vector2i = Vector2i(-1, -1)  # 드래그 시작 그리드 위치
var drag_visual_offset: Vector2 = Vector2.ZERO    # 터치 → 슬라임 중심 오프셋
```

### 3.3 입력 처리 흐름 (board.gd _input)

```gdscript
func _input(event: InputEvent) -> void:
    if is_processing: return
    if GameManager.current_state != GameManager.GameState.BATTLE: return

    # ── 드래그 시작 ───────────────────────────────────────────────────────
    if _is_press_event(event):
        var local_pos = _to_local_pos(event)
        var grid_pos  = _world_to_grid(local_pos)

        if not _is_valid_grid_pos(grid_pos): return

        if grid_pos == generator_pos:
            generator.tap()  # 생성기 탭
            return

        var slime = board[grid_pos.y][grid_pos.x]
        if slime != null:
            _start_drag(slime, grid_pos, local_pos)

    # ── 드래그 중 ─────────────────────────────────────────────────────────
    elif _is_motion_event(event) and dragging_slime != null:
        var local_pos = _to_local_pos(event)
        dragging_slime.position = local_pos - drag_visual_offset
        _highlight_merge_targets(dragging_slime.level)

    # ── 드래그 종료 ───────────────────────────────────────────────────────
    elif _is_release_event(event) and dragging_slime != null:
        var local_pos = _to_local_pos(event)
        var drop_grid = _world_to_grid(local_pos)
        _end_drag(drop_grid)
```

### 3.4 드롭 판정 로직

```gdscript
func _end_drag(drop_grid: Vector2i) -> void:
    var slime   = dragging_slime
    var from    = drag_origin_pos
    dragging_slime = null
    _clear_highlights()

    # 보드 밖 또는 생성기 칸 → 원위치
    if not _is_valid_grid_pos(drop_grid) or drop_grid == generator_pos:
        _return_to_origin(slime, from)
        return

    var target = board[drop_grid.y][drop_grid.x]

    if target == null:
        # 빈 칸 → 이동
        _move_slime(slime, from, drop_grid)
    elif target.level == slime.level:
        # 같은 레벨 → 합체
        _merge(slime, target, from, drop_grid)
    else:
        # 다른 레벨 → 원위치
        _return_to_origin(slime, from)
```

### 3.5 슬라임 이동 (빈 칸 드롭)

```gdscript
func _move_slime(slime: Slime, from: Vector2i, to: Vector2i) -> void:
    board[from.y][from.x] = null
    board[to.y][to.x]     = slime
    slime.grid_position   = to
    # 짧은 Tween으로 이동 애니메이션
    var tween = create_tween()
    tween.tween_property(slime, "position", _grid_to_world(to), 0.1)
    slime.set_drag_state(false)
```

### 3.6 합체 로직 (_merge)

```gdscript
func _merge(mover: Slime, target: Slime, from: Vector2i, to: Vector2i) -> void:
    is_processing = true
    board[from.y][from.x] = null
    board[to.y][to.x]     = null

    var tween = create_tween()
    tween.tween_property(mover, "position", _grid_to_world(to), 0.1)
    await tween.finished

    target.queue_free()
    var new_level = mover.level + 1
    mover.set_level(new_level)
    mover.grid_position = to
    board[to.y][to.x]   = mover
    mover.set_drag_state(false)

    slime_merged.emit(new_level)  # 데미지 누적 (즉시 몬스터 HP 차감)
    is_processing = false
    # ※ turn_ended는 emit하지 않음 — ATTACK 버튼이 턴 종료
```

---

## 4. ATTACK 버튼 및 새 턴 구조

### 4.1 main.tscn UI 추가

```
UI (CanvasLayer)
├── ...기존 노드들...
└── AttackButton (Button)
      offset_left  = 160
      offset_top   = 950
      offset_right = 560
      offset_bottom = 1020
      text = "ATTACK!"
      theme_override_font_sizes/font_size = 36
```

### 4.2 턴 종료 흐름

```gdscript
# main.gd
@onready var attack_button: Button = $UI/AttackButton

func _ready():
    ...
    attack_button.pressed.connect(_on_attack_pressed)
    GameManager.player_hp_changed.connect(_on_player_hp_changed)

func _on_attack_pressed() -> void:
    if GameManager.current_state != GameManager.GameState.BATTLE:
        return
    if $Board.is_processing:
        return
    $Board.end_player_turn()
```

```gdscript
# board.gd
func end_player_turn() -> void:
    is_processing = true

    # 1. 몬스터 반격
    if GameManager.monster != null:
        GameManager.monster.attack_player()

    # 2. 생성기 1 재충전
    generator.recharge(1)

    # 3. 데드락 체크
    if _is_deadlocked():
        GameManager.trigger_game_over()
        is_processing = false
        return

    is_processing = false
```

### 4.3 ATTACK 버튼 활성화 조건

| 상태 | 버튼 |
| :--- | :---: |
| BATTLE + is_processing=false | 활성화 |
| BATTLE + is_processing=true | 비활성화 (dim) |
| UPGRADE / GAME_OVER | 숨김 |

```gdscript
# main.gd — 버튼 상태 동기화
func _update_attack_button() -> void:
    attack_button.visible = (GameManager.current_state == GameManager.GameState.BATTLE)
    attack_button.disabled = $Board.is_processing
```

---

## 5. 시각 피드백 설계

### 5.1 slime.gd 드래그 상태 추가

```gdscript
var is_dragging: bool = false

func set_drag_state(dragging: bool) -> void:
    is_dragging = dragging
    if dragging:
        modulate.a = 0.7        # 반투명
        scale      = Vector2(1.1, 1.1)  # 살짝 확대
        z_index    = 10         # 다른 슬라임 위에 렌더링
    else:
        modulate.a = 1.0
        scale      = Vector2(1.0, 1.0)
        z_index    = 0
        if is_selected:
            modulate = _level_to_color(level).lightened(0.35)
        else:
            modulate = _level_to_color(level)
```

### 5.2 합체 가능 타겟 하이라이트 (board.gd)

```gdscript
func _highlight_merge_targets(level: int) -> void:
    for row in range(GRID_SIZE):
        for col in range(GRID_SIZE):
            var slime = board[row][col]
            if slime == null: continue
            if slime == dragging_slime: continue
            if slime.level == level:
                slime.set_highlight(true)   # 밝게
            else:
                slime.set_highlight(false)  # 어둡게

func _clear_highlights() -> void:
    for row in range(GRID_SIZE):
        for col in range(GRID_SIZE):
            var slime = board[row][col]
            if slime != null:
                slime.set_highlight(false)
```

```gdscript
# slime.gd 추가
func set_highlight(on: bool) -> void:
    if on:
        modulate = _level_to_color(level).lightened(0.4)
    else:
        modulate = _level_to_color(level)
```

### 5.3 데미지 팝업 (선택적 구현)

합체 시 `"+{level}"` 텍스트가 슬라임 위치에서 위로 떠오르다 사라짐.
- Label 노드를 동적 생성 후 Tween으로 y 이동 + alpha 페이드아웃 (0.5초).

---

## 6. 데드락 판정 변경

```gdscript
# board.gd
func _is_deadlocked() -> bool:
    # 조건 1: 빈 칸이 있으면 데드락 아님
    if not get_empty_cells().is_empty():
        return false

    # 조건 2: 생성기 충전량이 남아있으면 데드락 아님 (새 슬라임 생성 가능)
    if generator.charges > 0:
        return false

    # 조건 3: 같은 레벨 쌍이 하나라도 있으면 데드락 아님
    var levels_seen: Array = []
    for row in range(GRID_SIZE):
        for col in range(GRID_SIZE):
            if Vector2i(col, row) == generator_pos:
                continue
            var lv = board[row][col].level
            if lv in levels_seen:
                return false
            levels_seen.append(lv)

    return true
```

---

## 7. 신호 흐름 변경 요약

### 기존 흐름
```
Board._merge() → slime_merged.emit() → GameManager.deal_damage()
             → spawn_random_slime()
             → turn_ended.emit() → monster.attack_player()
```

### 새 흐름
```
Board._merge() → slime_merged.emit() → GameManager.deal_damage()
             # 턴 종료 없음. 플레이어가 자유롭게 추가 합체 가능

AttackButton.pressed → Board.end_player_turn()
             → monster.attack_player()
             → generator.recharge(1)
             → _is_deadlocked() 체크
```

---

## 8. 구현 순서 (Do Phase 가이드)

```
Step 1. generator.gd / generator.tscn 생성
Step 2. board.gd — 생성기 연동, generator_pos 가드 로직
Step 3. board.gd — 드래그 입력 시스템 (_start_drag, _end_drag)
Step 4. board.gd — _move_slime, _merge, _return_to_origin
Step 5. board.gd — end_player_turn() (ATTACK 버튼 핸들러)
Step 6. board.gd — 새 _is_deadlocked()
Step 7. slime.gd — set_drag_state(), set_highlight()
Step 8. main.tscn — AttackButton 노드 추가
Step 9. main.gd — AttackButton 연결, _update_attack_button()
Step 10. 테스트 & 밸런스 (생성기 충전량, 드롭 판정 영역)
```

---

## 9. 테스트 플랜

| 테스트 항목 | 검증 내용 |
| :--- | :--- |
| 생성기 탭 | 충전량 소모 후 인접 빈 칸에 Lv1 슬라임 생성 |
| 생성기 충전량 0 | 탭해도 아무 반응 없음 |
| ATTACK 버튼 | 누르면 몬스터 반격, 생성기 1 재충전 |
| 드래그-합체 | 같은 레벨 위 드롭 시 합체, 데미지 발생 |
| 드래그-이동 | 빈 칸 드롭 시 슬라임 위치 이동 |
| 드래그-취소 | 다른 레벨 또는 보드 밖 드롭 시 원위치 복귀 |
| 하이라이트 | 드래그 중 합체 가능 슬라임만 밝게 표시 |
| 데드락 | 빈 칸 0 + 충전량 0 + 동일 레벨 쌍 없음 → Game Over |
| 연속 합체 | ATTACK 전 여러 번 합체 시 데미지 누적 정상 동작 |
