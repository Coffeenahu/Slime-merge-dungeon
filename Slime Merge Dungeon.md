# Slime Merge Dungeon
Mobile Roguelike Puzzle Game  
Version: Draft v1

---

# 1. Game Overview

**Working Title:** Slime Merge Dungeon  

**Genre**
- Puzzle
- Roguelike
- Turn-based strategy

**Platform**
- Mobile (Android / iOS)

**Core Idea**

The player merges slime blocks on a board to generate attacks against enemies.  
Each merge increases slime level and deals damage equal to that level.  

After defeating enemies, the player selects random upgrades, creating a roguelike gameplay loop where each run is different.

---

# 2. Core Gameplay Loop


Move slimes
↓
Merge slimes
↓
Damage dealt to monster
↓
Monster attacks player
↓
Monster defeated
↓
Choose upgrade
↓
Next monster


This loop repeats until the player dies.

---

# 3. Screen Layout

## Top Area
Monster information

Example


Goblin
HP: 20


---

## Center Area
4x4 puzzle board

Example


[ 1 ][ 1 ][ 2 ][ ]
[ 2 ][ ][ ][ ]
[ ][ ][ ][ ]
[ ][ ][ ][ ]


Numbers represent slime level.

---

## Bottom Area

Player information


HP: 20
Turn: 3


---

# 4. Slime System

## Basic Rule

Merge identical slime levels.


1 + 1 → 2
2 + 2 → 3
3 + 3 → 4


When a merge happens:


Damage = slime level


Example


3 + 3 → 4

Monster takes 4 damage


---

# 5. Monster System

Each stage has one monster.

Example monsters

| Monster | HP | Attack |
|-------|----|----|
| Goblin | 20 | 3 |
| Orc | 30 | 5 |
| Slime King | 50 | 7 |

After the player's turn:


Monster attacks


---

# 6. Roguelike Upgrade System

After defeating a monster, the player chooses **1 of 3 random upgrades**.

Example


Merge damage +1

Player HP +5

Bomb block appears


Chosen upgrade applies for the rest of the run.

---

# 7. Special Blocks (Future Feature)

Not required for MVP.

Examples

| Block | Effect |
|------|------|
Bomb | Destroy nearby blocks |
Lightning | Attack entire column |
Heal | Restore player HP |

---

# 8. Win / Lose Conditions

## Win


Monster HP reaches 0


Player proceeds to next battle.

---

## Lose


Player HP reaches 0


Game Over.

---

# 9. MVP Scope (First Playable Version)

Only implement the following:

- 4x4 board
- Slime movement
- Slime merging
- Damage calculation
- Monster HP
- Monster attack
- Game Over screen

Not required for MVP:

- upgrades
- special blocks
- bosses

---

# 10. Development Roadmap

Recommended development order.

### Step 1
Create board


4x4 grid array


---

### Step 2
Spawn slimes

Random level 1 slimes.

---

### Step 3
Movement system

Options

- Swipe direction (recommended)
- Drag blocks

---

### Step 4
Merge logic


1+1
2+2
3+3


---

### Step 5
Damage system


damage = merged slime level


---

### Step 6
Monster system


HP
Attack


---

### Step 7
Game Over

Player HP reaches zero.

---

# 11. Recommended Tech Stack

For **vibe coding + mobile development**, the recommended stack is:

## Game Engine
Godot

## Language
GDScript (Python-like syntax)

Advantages

- Very beginner friendly
- Lightweight engine
- Fast 2D development
- Easy mobile export

---

# 12. Project Structure (Example)


Main Scene
├ GameManager
├ Board
│ ├ Tile
│ ├ Slime
├ Monster
└ UI


---

# 13. Data Structure

## Slime


level
position


---

## Monster


name
hp
attack


---

# 14. Estimated Development Size

Approximate estimate (may vary):


3 ~ 7 days for MVP


Estimated code size


1000 ~ 1500 lines


---

# 15. Future Expansion Ideas

Gameplay expansion

- Upgrade system
- Boss battles
- Skill system
- Multiple characters

Content expansion

- 20+ monsters
- 10+ block types

---

# 16. Reference Game Concepts

Conceptually inspired by:

- 2048-style merge puzzle
- Roguelike progression systems

(Not a direct clone of any specific game.)

---

# End of Document