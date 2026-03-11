# Design: Slime Merge Dungeon (Full Technical Spec)

> Version: 1.2.0 | Created: 2026-03-11 | Updated: 2026-03-11 | Status: Updated (구현 반영)

## 1. 개요 (Overview)
본 문서는 'Slime Merge Dungeon'의 상세 기술 설계를 정의합니다. 2048 방식의 퍼즐 이동과 턴제 전투 시스템을 결합한 모바일 게임으로, Godot 4.x 엔진과 GDScript를 주 기술 스택으로 사용합니다.

## 2. 아키텍처 및 폴더 구조 (Architecture & Structure)

### 2.1 프로젝트 구조 (Folder Structure)

> **[구현 변경 반영]** `ui_layer.tscn` / `ui_manager.gd`는 현재 규모에서 불필요한 복잡성으로 판단,
> UI를 `main.tscn` 내 `CanvasLayer`로 인라인 통합하고 `main.gd`에서 직접 관리하는 것으로 변경.

```text
/project
  ├── /scenes
  │     ├── main.tscn          # 전체 게임 흐름 관리 + HUD UI (CanvasLayer 내장)
  │     ├── board.tscn         # 4x4 퍼즐 보드 씬
  │     ├── slime.tscn         # 개별 슬라임 개체 씬 (120×120 px)
  │     └── monster.tscn       # 몬스터 개체 씬 (Body + NameLabel + HPBar)
  ├── /scripts
  │     ├── game_manager.gd    # 게임 상태 및 플레이어 데이터 관리 (Autoload)
  │     ├── board.gd           # 이동/합성/생성/데드락 로직
  │     ├── slime.gd           # 슬라임 데이터 및 애니메이션
  │     ├── monster.gd         # 몬스터 AI 및 스탯
  │     └── main.gd            # UI 갱신, 신호 연결, 씬 전환 관리
  └── /data
        ├── monsters.json      # 몬스터 밸런스 데이터 (스테이지별)
        └── upgrades.json      # 로그라이크 강화 옵션 데이터
```

### 2.2 시스템 씬 구조 (Scene Tree)
- **Main**: 최상위 노드. `GameManager`가 상태 제어.
- **Board**: 4x4 그리드(`Array[Array]`)를 관리하며 스와이프 입력을 처리.
- **Monster**: 현재 스테이지의 몬스터 정보를 시각화하고 공격 애니메이션 수행.
- **UI**: 플레이어 HP, 몬스터 HP, 업그레이드 선택 패널 등 관리.

## 3. 게임 상태 시스템 (Game State System)

`GameManager`에서 `enum`을 통해 전역 상태를 관리합니다.
```gdscript
enum GameState {
    MAIN_MENU,        # 메인 화면
    BATTLE,           # 전투 중 (플레이어 턴/몬스터 턴)
    UPGRADE,          # 몬스터 처치 후 강화 선택
    GAME_OVER         # 플레이어 사망 또는 보드 데드락
}
```

## 4. 상세 메카닉 설계 (Detailed Mechanics)

### 4.1 2048 이동 및 합성 알고리즘 (Board.gd)
- **데이터 구조**: `var board: Array[Array] = [[null, ...], ...]` (4x4 2차원 배열)
- **이동 단계**:
    1. 입력(Up, Down, Left, Right) 방향에 따라 그리드 스캔 순서 결정.
    2. 슬라임을 이동 가능한 가장 먼 빈 칸으로 이동.
    3. 이동 경로에 동일 레벨 슬라임이 있을 경우 **병합(Merge)**.
    4. 병합 시: `merged_level = a.level + 1`, `GameManager.deal_damage(merged_level)` 호출.
- **생성**: 모든 이동이 끝난 후 빈 칸 중 하나를 선택하여 Lv.1(90%) 또는 Lv.2(10%) 슬라임 생성.

### 4.2 전투 시스템 (Combat System)
- **플레이어 공격**: `Board.gd`에서 병합 발생 시 `deal_damage` 신호를 발생시켜 몬스터 HP 차감.
- **몬스터 공격**: 플레이어의 모든 이동/합성 및 슬라임 생성이 완료된 후 몬스터가 `attack_player()` 실행.
- **상태 변화**: 몬스터 HP <= 0 일 경우 `UPGRADE` 상태로 전환, 플레이어 HP <= 0 일 경우 `GAME_OVER` 전환.

## 5. 데이터 및 통신 (Data & Signals)

### 5.1 주요 신호 (Signals)

**Board.gd**
- `signal slime_merged(level: int)`: 슬라임 합성 시 발생. 데미지 계산용. → `GameManager.deal_damage()`로 자동 연결.
- `signal turn_ended`: 모든 슬라임 이동 Tween 완료 후 발생. 몬스터 공격 트리거.

**GameManager.gd**
- `signal monster_defeated()`: 몬스터 처치 시 발생. 업그레이드 화면 표시용. → `Main._on_monster_defeated()`로 연결.
- `signal player_hp_changed(new_hp: int)`: 플레이어 HP 변경 시 발생. HP 레이블 UI 갱신용.
- `signal game_over_triggered()`: 게임 오버 조건 충족 시 발생. Game Over 화면 표시용.

**Monster.gd**
- `signal hp_changed(new_hp: int)`: 몬스터 HP 변경 시 발생. HP바 갱신용.
- `signal defeated()`: 몬스터 처치 내부 이벤트. `GameManager.on_monster_defeated()`로 연결.

### 5.2 플레이어 스탯 (GameManager.gd)
- `player_hp: int = 20`
- `player_max_hp: int = 20`
- `current_stage: int = 1`

### 5.3 헬퍼 함수 (GameManager.gd)
- `heal_player(amount: int)`: 플레이어 HP를 `player_max_hp` 상한으로 회복. 힐링 업그레이드용.
- `resume_battle()`: `UPGRADE` → `BATTLE` 상태 전환. 업그레이드 선택 완료 후 호출.
- `trigger_game_over()`: `GAME_OVER` 상태 전환 및 `game_over_triggered` 신호 발생. 중복 호출 방지 처리 포함.

### 5.4 스테이지별 몬스터 스탯 공식
```
hp     = 20 + current_stage × 10
attack = 2  + current_stage
```
> 향후 `data/monsters.json`으로 대체 예정.

## 6. UI 및 연출 (Visuals & UI)

### 6.1 레이아웃 (720 × 1280, 모바일 세로)
```
y=  20-70   StageLabel         (Stage N)
y= 100-320  Monster 씬         (Body 400×180 + HPBar)
y= 380-860  Board 씬           (480×480 = 4×120px)
y= 890-940  PlayerHPLabel      (HP: N / 20)
```
- UI는 `CanvasLayer`로 항상 최상단 렌더링.
- GameOverPanel (전체 화면 어두운 오버레이) / UpgradePanel (중앙 모달) 기본 `visible=false`.

### 6.2 애니메이션
- **슬라임 이동**: `Tween`으로 Position을 `0.1초` 내 보간 (Board._sync_positions).
- **슬라임 합성**: `Tween`으로 Scale `1.0 → 1.3 → 1.0` pop 효과 (Slime._play_merge_animation).
- **몬스터 피격**: `modulate` 색상 Tween으로 빨간 플래시 (`Color(1.5, 0.3, 0.3) → White`, 0.2초).
- **몬스터 공격**: Position을 플레이어 방향(y+30)으로 돌진 후 복귀 Tween (0.25초).
> 향후 `Shader` Flash / `CameraShake` 업그레이드 예정.

### 6.3 입력 시스템 (Board.gd)
- **모바일 (우선)**: `InputEventScreenTouch` — 터치 시작점 저장, 릴리즈 시 delta 계산.
  - `SWIPE_THRESHOLD = 40.0 px` 이상이어야 스와이프로 인식.
  - `abs(delta.x) >= abs(delta.y)` → 수평 방향, 그 외 → 수직 방향.
- **키보드 (PC 테스트)**: 방향키(`KEY_LEFT/RIGHT/UP/DOWN`) — echo 방지 적용.
- Tween 진행 중(`is_processing = true`) 또는 BATTLE 외 상태에서 입력 무시.

### 6.4 게임 재시작
- `Main._on_restart_pressed()` → `get_tree().reload_current_scene()` 으로 씬 전체 리로드.
- `GameManager.player_hp` / `current_stage` 는 재로드 전 초기화.

## 7. 데드락 판정 알고리즘 (Board.gd)

```gdscript
func _is_deadlocked() -> bool:
    if not get_empty_cells().is_empty():
        return false  # 빈 칸이 있으면 데드락 아님
    # 인접한 동일 레벨 쌍이 하나라도 있으면 데드락 아님
    for row in range(GRID_SIZE):
        for col in range(GRID_SIZE):
            var level = board[row][col].level
            if col + 1 < GRID_SIZE and board[row][col+1].level == level: return false
            if row + 1 < GRID_SIZE and board[row+1][col].level == level: return false
    return true  # 보드 꽉 참 + 가능한 합성 없음 → Game Over
```
- `turn_ended` 신호 처리(`_on_turn_ended`)에서 몬스터 반격 후 즉시 판정.

## 8. 테스트 플랜 (Test Plan)

| 테스트 항목 | 검증 내용 |
| :--- | :--- |
| **스와이프 방향성** | 상/하/좌/우 입력에 따라 모든 슬라임이 정확한 방향으로 끝까지 이동하는가? |
| **연쇄 합성** | 한 번의 스와이프로 여러 슬라임이 동시에 또는 연속적으로 합성되는가? |
| **데미지 전달** | 합성된 슬라임의 레벨과 동일한 데미지가 몬스터 HP에 반영되는가? |
| **스테이지 전이** | 몬스터 처치 후 업그레이드 창이 뜨고, 선택 후 다음 몬스터가 생성되는가? |
| **데드락 판정** | 보드가 가득 차고 더 이상 합성이 불가능할 때 Game Over가 정상 작동하는가? |
