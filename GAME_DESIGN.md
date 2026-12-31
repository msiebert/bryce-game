# Game Design Notes

Working notes from brainstorming. There is no title yet.

## Overview

A co-op 3D game for up to 4 players, mixing the loop of Kirby Air Ride with the character play of a MOBA.

- **Engine:** Godot 4
- **Players:** up to 4, local split screen
- **Input:** controller support
- **Style:** co-op; players work together

## Theme: Bug Backyard

Players are bugs defending their home against a mythical enemy. It is a race against time: the bugs gather strength before the threat arrives.

**Why this theme:** it allows a lot of variety in both playable characters and bosses.

**Bosses** are things like anthropomorphic seasons (an autumn spirit, a winter storm spirit) or something like a big dog.

## Match structure

1. **Pick a character.** Each player chooses a bug at the start.
2. **Gathering phase (5 to 7 minutes).** Players explore a small to medium map, defeat minions to level up, and collect loot and resources to improve their character.
3. **Boss fight.** All players are brought into the same fight and try to beat the boss together.

## Characters and abilities

- Characters play like MOBA champions, on foot. There are **no vehicles**, unlike Kirby Air Ride. Riding only happens through abilities, such as the Roly-Poly's ultimate.
- Downed players can be **revived** by teammates.
- Each character has **4 abilities**: 3 regular and 1 ultimate.
- Every character also has a **basic attack** on its own button, so everyone (healers too) can do some damage. Each bug's attack has its own flavor, such as a Ladybug bonk or a Rhino Beetle headbutt.
- All abilities run on **time-based cooldowns**.
- Items and stats **reduce cooldowns** or **make abilities stronger**.

## Ability loadouts

- **2 basic abilities are locked** to the bug.
- The **3rd basic ability** is picked from a shared set that every bug has access to.
- Each loadout has **one ultimate**.
- Players make their pick on the select screen, before the game starts.

## Champion abilities

In progress.

The planned roster is **12 bugs, 3 in each of 4 roles:** tanks, healers, front liners and supports.

### Tanks

Each tank has one blocking ability, one attack move and an ultimate. The block can shield a downed teammate while others revive them.

| Tank | Attack move (locked) | Block (locked) | Ultimate |
|---|---|---|---|
| Rhino Beetle | **Horn Charge** | **Shell Guard:** a front shield held over a downed ally | **Stampede:** sprints in a straight line, unstoppable, knocking enemies aside and shrugging off hits. Can carry the boss's attention with it. |
| Goliath Beetle | **Ground Pound** | **Bulwark:** a planted guard that blocks everything from one direction | **Titan Stance:** plants itself with a glowing shell, forcing the boss to target it while it takes much less damage. Needs tuning. |
| Roly-Poly | **Roll Over** | **Curl Up:** a full guard held over a downed friend | **Fortress Ball:** curls into a big armored ball and rolls over minions. Teammates can hop on and ride, protected. |

### Ladybug (healer)

**Spot Burst:** heals in a ring. How the healing is split depends on the Ladybug's own HP.

- **Above half HP:** more of the healing goes to teammates, since the Ladybug is basically fine.
- **Below half HP:** the Ladybug also heals herself, so teammates get less.

Suggestion, not yet decided: shift the split gradually as HP drops, instead of switching sharply at half.

### Firefly (airborne support)

A flying support that attacks from the air and helps the team, rather than healing or tanking.

- **Basic attack:** a quick bolt of light from the air.
- **Glow Mark** (locked): tags an enemy so it takes extra damage from the whole team.
- **Lantern Trail** (locked): dashes through the air, leaving a glowing path that speeds up allies who touch it.
- **Flash Nova** (ultimate): a burst of light that stuns nearby enemies and briefly makes the team's attacks hit harder.
- **Flying:** dodges ground attacks but is weak to anti-air attacks.

## Scoring

At the end, the game shows how many points each player got.

- One point system where useful actions earn points, so support players can compete with damage dealers.
- Tracks damage, and also teamwork such as healing and assists.

Suggestions, not yet decided:

- Also score shielding, damage blocked, helpful buffs and saving allies.
- Weight points by role, so a lot of healing is worth as much as a lot of damage.
- Award titles such as Best Guardian or Hive Hero.

## End-of-round titles

Players also get fun, playful titles at the end of a round. These aren't only about who did best.

Title ideas, not yet decided:

| Title | Awarded for |
|---|---|
| Ambulance | Most healing |
| Doormat | Taking the most hits |
| Dung Beetle | Hoarding the most loot |
| Cicada | The most ability spam |
| Mosquito | Stealing the most last hits |
| Moth | Dying near the light the most |

## Ideas not yet decided

Suggestions from brainstorming, to keep or drop.

- **Champions:** beetle (tank), dragonfly (nimble), spider (poison), mantis (assassin), ladybug (healer)
- **Bosses:** Frost Queen, Autumn Wraith, Storm Giant, hornet queen, giant spider, lawnmower
- **Minions and loot:** aphids and mold as minions; nectar and bottle caps as loot
- **Boss variety:** each match picks a different boss

## Open questions

- What is the game called?
- Is the home being defended the bugs' own colony, the house, or both?
- How do abilities map to controller buttons?
- What abilities are in the shared set, and how many are there?
- Is each bug's ultimate locked, or can players choose it?
