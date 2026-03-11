# Slime Merge Dungeon
Game Design Document (GDD) v2

---

# 1. High Concept

**Title:** Slime Merge Dungeon  
**Genre:** Roguelike Puzzle / Turn-Based Strategy  
**Platform:** Mobile (Android / iOS)  
**Engine (planned):** Godot  
**Language:** GDScript  

## Game Pitch

Slime Merge Dungeon is a roguelike puzzle game where players merge slimes on a grid to generate attacks against monsters.  
Each merge increases slime level and deals damage to enemies. Players must strategically merge slimes to survive increasingly difficult battles while collecting upgrades.

---

# 2. Target Design Goals

Primary goals:

- Simple to learn
- Strategic depth
- Short play sessions (3–10 minutes)
- High replayability via roguelike mechanics

**Target session length:** 약 5분

---

# 3. Core Gameplay Loop

Player Turn  
→ 보드 이동  
→ 슬라임 합치기  
→ 몬스터에게 데미지

Monster Turn  
→ 몬스터 공격

If monster defeated  
→ 업그레이드 선택  
→ 다음 몬스터 등장

이 루프가 플레이어가 죽을 때까지 반복된다.

---

# 4. Board System

**보드 크기**


4 x 4 grid


각 칸은 다음 중 하나를 가진다.

- Empty
- Slime (level 1 이상)

예시


[1][1][2][ ]
[2][ ][ ][ ]
[ ][ ][ ][ ]
[ ][ ][ ][ ]


---

# 5. Movement System

MVP에서는 **2048 스타일 이동**을 사용한다.

플레이어 입력

- Swipe Up
- Swipe Down
- Swipe Left
- Swipe Right

모든 슬라임이 해당 방향으로 이동한다.

같은 레벨이 충돌하면 merge.

예

Before


[1][1][ ]


Swipe Left


[2][ ][ ]


---

# 6. Slime Merge System

Merge 규칙


1 + 1 → 2
2 + 2 → 3
3 + 3 → 4


데미지 계산


Damage = merged slime level


예


3 + 3 → 4
Monster takes 4 damage


---

# 7. Slime Spawn System

플레이어 턴이 끝나면


새 슬라임 1개 생성


확률


Level 1 : 90%
Level 2 : 10%


위치


랜덤 빈 타일


보드가 가득 찬 경우


더 이상 merge 불가능 → 패배


---

# 8. Monster System

각 스테이지마다 몬스터 1마리 등장

몬스터 속성

- Name
- HP
- Attack Damage
- (Future) Special Ability

예시

| Monster | HP | Attack |
|-------|----|----|
| Goblin | 20 | 3 |
| Orc | 30 | 5 |
| Slime King | 50 | 7 |

턴 흐름


Player action
→ Merge
→ Monster takes damage
→ Monster attacks


---

# 9. Player System

플레이어 속성


HP
Max HP


초기값


HP = 20


패배 조건


HP <= 0


---

# 10. Upgrade System (Roguelike)

몬스터 처치 시


랜덤 업그레이드 3개 제시
1개 선택


예시

### Damage upgrades

- Merge damage +1
- Level 4 merge → double damage

### Survival upgrades

- Max HP +5
- Heal 5 HP

### Board upgrades

- Start battle with level 2 slime
- Level 2 spawn chance increase

목표 업그레이드 개수


15 ~ 20


---

# 11. Difficulty Curve

예시 몬스터 진행

Stage 1  
HP 20

Stage 2  
HP 25

Stage 3  
HP 30

Stage 4  
HP 40

Stage 5  
Boss

---

# 12. Special Blocks (Future Feature)

Bomb


주변 타일 파괴


Lightning


행 또는 열 공격


Heal Slime


Merge 시 플레이어 체력 회복


※ MVP 이후 추가

---

# 13. Game States

게임 상태


Main Menu
Run Start
Battle
Upgrade Selection
Game Over


Future


Meta Progression


---

# 14. UI Layout

상단


Monster sprite
Monster HP bar


중앙


4x4 Board


하단


Player HP
Swipe input


---

# 15. Visual Style

아트 방향

- 귀여운 몬스터
- 컬러풀한 슬라임
- 숫자가 잘 보이게 디자인

모바일 캐주얼 퍼즐 스타일

---

# 16. Sound Design (Later)

사운드 종류

- Merge sound
- Attack sound
- Monster hit
- Monster death
- UI click

MVP에서는 생략 가능

---

# 17. MVP Feature List

필수 기능

- 4x4 Board
- Swipe Movement
- Merge Logic
- Slime Spawn
- Monster HP
- Monster Attack
- Player HP
- Game Over

---

# 18. Post-MVP Roadmap

Phase 2

- Upgrade System
- Special Blocks
- More Monsters

Phase 3

- Boss fights
- Meta progression
- Unlockable characters

---

# 19. Estimated Development Scope

Prototype


2 ~ 3 days


MVP


5 ~ 7 days


Polished demo


2 ~ 3 weeks


---

# 20. Risks

가능한 문제

- 보드가 너무 빨리 막힘
- RNG가 너무 크게 작용
- 데미지 밸런스 붕괴

플레이 테스트로 조정 필요

---

# End of Document