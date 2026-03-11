# Slime Merge Dungeon
Technical Design Document (TDD)

Version: v1  
Target Engine: Godot  
Language: GDScript  
Platform: Mobile (Android / iOS)

---

# 1. Technical Overview

이 문서는 Slime Merge Dungeon 게임의 **기술적 구조**를 정의한다.

목표

- 간단한 구조
- 확장 가능한 시스템
- 바이브코딩 친화적 설계

핵심 시스템

- Board System
- Merge Logic
- Slime Spawn
- Monster Combat
- Game State Management
- UI System

---

# 2. Project Folder Structure

Godot 프로젝트 구조


/project
/scenes
main.tscn
board.tscn
slime.tscn
monster.tscn
ui.tscn

/scripts
    game_manager.gd
    board.gd
    slime.gd
    monster.gd
    ui_manager.gd

/data
    monsters.json
    upgrades.json

/assets
    /sprites
    /sounds

---

# 3. Scene Architecture

Main Scene


Main
├ GameManager
├ Board
├ Monster
└ UI


각 컴포넌트 역할

GameManager  
전체 게임 상태 관리

Board  
슬라임 그리드 관리

Monster  
몬스터 상태 관리

UI  
HP, 메뉴, 게임오버 화면

---

# 4. Game State System

GameManager에서 관리

Game States


MAIN_MENU
BATTLE
UPGRADE
GAME_OVER


예시 코드 구조

```gdscript
enum GameState {
    MAIN_MENU,
    BATTLE,
    UPGRADE,
    GAME_OVER
}

var current_state = GameState.BATTLE
5. Board System

Board 크기

4 x 4 grid

데이터 구조

var board = [
    [null,null,null,null],
    [null,null,null,null],
    [null,null,null,null],
    [null,null,null,null]
]

각 칸

null = empty
Slime object = slime 존재
6. Slime Object

Slime Scene

Slime
 ├ Sprite
 └ Label (level 표시)

슬라임 데이터

class_name Slime

var level:int
var grid_position:Vector2i
7. Swipe Movement System

입력 처리

InputEventScreenDrag
InputEventScreenTouch

스와이프 방향 판단

LEFT
RIGHT
UP
DOWN

Board script에서 처리

func swipe(direction):
    move_slimes(direction)
    merge_slimes()
    spawn_slime()
8. Merge Algorithm

기본 규칙

같은 level 충돌 → merge

예

1 + 1 → 2
2 + 2 → 3

Merge 과정

슬라임 이동

같은 level 체크

merge

damage 계산

예시 코드

func merge(a, b):
    var new_level = a.level + 1
    create_slime(new_level)
9. Damage System

데미지 계산

damage = merged_slime_level

GameManager에 전달

GameManager.deal_damage(level)

Monster에서 HP 감소

10. Slime Spawn System

턴 종료 시 실행

spawn_slime()

확률

90% level 1
10% level 2

코드 예

func random_slime_level():
    if randf() < 0.9:
        return 1
    else:
        return 2
11. Monster System

Monster Scene

Monster
 ├ Sprite
 └ HP Bar

데이터

class_name Monster

var hp:int
var attack:int
var name:String

공격

func attack_player():
    GameManager.player_take_damage(attack)
12. Player System

GameManager에 저장

var player_hp = 20
var player_max_hp = 20

데미지 처리

func player_take_damage(amount):
    player_hp -= amount

    if player_hp <= 0:
        game_over()
13. Upgrade System (Phase 2)

업그레이드 데이터

upgrades.json

예

[
 { "name":"Merge Damage +1" },
 { "name":"Max HP +5" },
 { "name":"Spawn Level2 Chance +" }
]

랜덤 선택

3개 후보 생성
플레이어 1개 선택
14. UI System

UI Scene

UI
 ├ Player HP Bar
 ├ Monster HP Bar
 ├ Upgrade Panel
 └ Game Over Screen

UIManager가 업데이트

update_hp()
show_game_over()
15. Input System

모바일 입력

Swipe
Tap

Godot 이벤트

InputEventScreenTouch
InputEventScreenDrag
16. Game Over Flow

조건

player_hp <= 0

GameManager

state → GAME_OVER

UI 표시

Game Over Screen
Restart Button
17. Performance Considerations

모바일 최적화

2D only

Sprite atlas 사용

Object pooling 가능

보드 크기가 작아 성능 문제 거의 없음.

18. Save System (Future)

저장 대상

High Score
Unlocked characters
Settings

Godot

FileAccess
JSON
19. Debug Tools

개발 편의 기능

Spawn Slime Button
Kill Monster Button
Damage Test
20. Development Milestones

Phase 1

Board + Swipe + Merge

Phase 2

Monster Combat

Phase 3

Upgrade System

Phase 4

UI Polish
End of Technical Design Document