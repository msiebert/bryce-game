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

## Combat mechanics

- **Breakable weak points:** combos can crack a boss's shell or legs.
- **Dodge:** every bug has a dodge roll. Nimble bugs like the Praying Mantis get fancier dodges (longer, briefly invulnerable, or with a counter). Heavy bugs like the Goliath Beetle get a short shoulder-shift.
- **Team combos:** different roles hit the same target in sequence, such as a Mantis strike, a tank shield, then a Firefly stun. The team gets a damage bonus and an on-screen callout.

**Scope:** no more new mechanics for now, so the tutorial stays short. The focus is on the bugs. Better mechanics can be added later.

## Tutorial

The game should have a tutorial, and it shouldn't be too long.

## Champion abilities

In progress.

The planned roster is **12 bugs, 3 in each of 4 roles:** tanks, healers, front liners and supports.

### Role stats

| Role | Health | Speed | Damage | Strength |
|---|---|---|---|---|
| Tank | Highest | Lowest | Moderate | Protecting the team |
| Healer | Second highest | Medium | Low | Strong healing |
| Front liner | Medium-low | Highest | Highest | Dealing damage |
| Support | Lowest | In between | In between | Most utility |

The **character selection screen** shows stat bars for each bug: health, speed and damage, and maybe healing or support power. Exact numbers are not set yet.

### Bug stats (first draft)

Bugs in the same role don't share the same health; each trades it against something else. Ratings are out of 10 and are a starting point to adjust.

| Bug | Role | Health | Speed | Damage | Trade-off |
|---|---|---|---|---|---|
| Rhino Beetle | Tank | 10 | 2 | 5 | Toughest, but slowest |
| Goliath Beetle | Tank | 9 | 3 | 6 | A bit less health, hits harder |
| Roly-Poly | Tank | 8 | 4 | 4 | Fastest tank, least health |
| Stag Beetle | Front liner | 6 | 7 | 8 | Sturdiest front liner, but slowest |
| Praying Mantis | Front liner | 5 | 10 | 9 | Fastest |
| Hornet | Front liner | 4 | 9 | 10 | Hits hardest, but most fragile |
| Firefly | Support | 3 | 6 | 5 | Fragile, but flies |
| Ladybug | Healer | 7 | 5 | 3 | Balanced healer |
| Honeybee | Healer | 6.5 | 6 | 3 | Quicker, a bit less health |
| Luna Moth | Healer | 7.5 | 4 | 2 | Sturdiest healer, but slowest |
| Spider | Support | 3.5 | 5 | 6 | Hits harder, moves slower |
| Dragonfly | Support | 2.5 | 7 | 4 | Fastest support, most fragile |

### Tanks

Each tank has one blocking ability, one attack move and an ultimate. The block can shield a downed teammate while others revive them.

| Tank | Attack move (locked) | Block (locked) | Ultimate |
|---|---|---|---|
| Rhino Beetle | **Horn Charge** | **Shell Guard:** a front shield held over a downed ally | **Stampede:** sprints in a straight line, unstoppable, knocking enemies aside and shrugging off hits. Can carry the boss's attention with it. |
| Goliath Beetle | **Ground Pound** | **Bulwark:** a planted guard that blocks everything from one direction | **Titan Stance:** plants itself with a glowing shell, forcing the boss to target it while it takes much less damage. Needs tuning. |
| Roly-Poly | **Roll Over** | **Curl Up:** a full guard held over a downed friend | **Fortress Ball:** curls into a big armored ball and rolls over minions. Teammates can hop on and ride, protected. |

### Front liners

| Front liner | Attack move (locked) | Second ability (locked) | Ultimate |
|---|---|---|---|
| Praying Mantis (duelist) | **Scythe Slash:** a quick three-hit combo | **Poised Strike:** braces briefly; if attacked, dodges and hits back hard | **Thousand Cuts:** locks onto one enemy and slashes it rapidly for a few seconds |
| Stag Beetle (grappler) | **Pincer Grab:** pins an enemy or minion | **Fling:** throws what it's holding, damaging what it hits | **Titan Throw:** hurls something huge at the boss for one heavy hit |
| Hornet (berserker) | **Sting Rush:** a fast charge that stabs the first enemy hit | **Frenzy:** attacks faster the lower its health gets | **War Buzz:** for a short time, every hit heals the Hornet |

### Supports (draft)

The Firefly's full kit is in its own section below.

| Support | First move (locked) | Second move (locked) | Ultimate |
|---|---|---|---|
| Firefly | **Glow Mark** | **Lantern Trail** | **Flash Nova** |
| Spider | **Silk Line:** pulls an ally out of danger | **Sticky Shot:** slows an enemy | **Web Trap:** a giant web that sticks or slows enemies so the team can pile on |
| Dragonfly | **Eagle Eye:** reveals a boss's weak points | **Air Lift:** carries an ally to safety | **Whirlwind:** pulls enemies together so the team can hit them all |

### Combos

- Combos are mainly for front liners. Other roles can have them too.
- Players **unlock combos by leveling up**, and a short card shows how to do each one.

| Front liner | Combo | Result |
|---|---|---|
| Praying Mantis | Hit, hit, Scythe Slash | Spinning finisher |
| Praying Mantis | Poised Strike counter, then Scythe Slash | Lunging flurry |
| Stag Beetle | Hit, then Pincer Grab | Longer stun |
| Stag Beetle | Fling right after a grab | The thrown target explodes on impact |
| Hornet | Two hits, then Sting Rush | Piercing dash |
| Hornet | Sting Rush while Frenzy is active | Leaves a stinging trail |

Suggestions for other roles, not yet decided: tanks chain a hit into a block for a counter-bash, and healers land a hit then heal for a bonus pulse.

### Healers (draft)

| Healer | First move (locked) | Second move (locked) | Ultimate |
|---|---|---|---|
| Ladybug | **Dewdrop Shot:** an aimed heal for one ally, even far away | **Spot Spray:** a short cone of sticky droplets that damages and slows enemies | **Lucky Spots:** heals allies in a radius and revives downed ones (split below) |
| Honeybee | **Honey Drop:** leaves a pool that heals allies standing in it | **Stinger Jab:** a quick poke that damages an enemy | **Hive Swarm:** a swarm of bees that heals allies and harasses enemies |
| Luna Moth | **Moon Dust:** a cloud that heals allies over time | **Wing Gust:** pushes enemies away | **Moonlight Veil:** a large glow where allies take less damage and slowly heal |

**Lucky Spots** splits its healing by the Ladybug's own HP:

- **Above half HP:** the healing goes to teammates, since the Ladybug is basically fine.
- **Below half HP:** the Ladybug heals itself more than its allies.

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
