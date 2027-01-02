# Game Design Notes

Working notes from brainstorming. There is no title yet.

## Overview

A co-op 3D game for up to 4 players, mixing the loop of Kirby Air Ride with the character play of a MOBA.

- **Engine:** Godot 4
- **Players:** up to 4, local split screen
- **Camera:** third person, so you can see your character and abilities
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

## Map

A large backyard seen from a bug's size, 200 bug lengths across. Crossing it takes about 30 seconds. Each area has its own floor, a landmark to climb, small things to break, and one big tough thing.

| Area | Where | Way up | Small breakable | Tough breakable (stat that breaks it) |
|---|---|---|---|---|
| Patio | Center | None: start point and boss arena | | |
| Flower Bed | North | Leaves winding up a giant sunflower | Seed pods | Giant bulb (Health) |
| Ant Hill | East, in tall grass | Four dirt terraces | Puffballs | Ant nest (Power) |
| Sandbox | South | Sand castle steps; buried loot all around | Sand towers | Sand fort (Cooldown) |
| Pond | West | Driftwood bridge over the water | Snail shells | Pearl clam (Speed) |
| Woodpile | North-west | Plank, then ivy; mushrooms up a stump | Spotted mushrooms | Hollow log (Power) |
| Vegetable Patch | North-east | Ivy trellis; a beanstalk | Tomatoes | Pumpkin (Health) |
| Picnic Table | South-east | Ruler to the bench, then ivy on the cloth | Sugar cubes | Cookie jar (Cooldown) |
| Potting Corner | South-west | Upturned pots to a watering can | Little pots | Old urn (Speed) |

- **Climbing:** walk into ivy to climb it, jump to spring off. Steps are never more than one jump apart. Orange mushrooms throw a bug about 9 up.
- **The house** stands along the south fence. Nobody can go in, but its balcony can be reached by the garden stairs or the ivy, and the awning above it by boxes and shelves. Pots and loot wait up there, and so do wasps. Strings of lights hang all over it.
- **The house tree** beside it has boughs to climb and a tire swing. In winter it is a Christmas tree.
- **High places** always hold a power-up (or a charm) and one stat patch, refilled after about 80 seconds.
- **Breakables** drop a stat patch or a power-up. Tough ones show the badge of the stat that breaks them: with none of it they take about 7 times as many hits as with a full bar. They always drop a power-up and two patches of that stat.
- **Falling in the pond** flings a bug back to the shore. Nobody gets hurt.

## Computer teammates

Anyone short of friends can add up to three on the select screen. Player 1 picks their bugs after their own; until then they fill the roles the team is missing. They share the humans' screens.

- They stay with the nearest human, fight what is close, use their abilities, heal, and pick up anyone who is down.
- They step out of marked attacks, but notice them a moment late.
- They leave all loot alone. When a human picks up a stat, they gain it too.
- They hit for 60% of what a human would, so they help without winning the match alone.
- Each counts as about half a player when the boss and camp guardians are scaled.

## Seasons

The boss is picked before the yard is built, and it sets the season: sky, light, lawn, trees, flowers, what drifts through the air, and a landmark between the Sandbox and the Picnic Table.

| Season | Boss | Landmark to climb | Also |
|---|---|---|---|
| Spring | The Lawnmower or The Mega Chicken | Cherry blossom tree, up its boughs | Falling petals, painted eggs |
| Summer | The Big Dog | Paddling pool: bounce off the water onto the rubber duck | Beach umbrella, towel, beach ball |
| Autumn | Autumn Wraith | Giant jack-o'-lantern, up a stack of pumpkins | Falling leaves, small jack-o'-lanterns, ghosts, gravestones |
| Winter | Winter Storm Spirit | Snowman, up a pile of presents | Snow, Christmas lights, candy canes; the pond is frozen and can be walked on |

## Bosses (draft)

Each game picks one boss at random. The Winter Storm Spirit has a 25% chance, and the other bosses share the rest equally. The same boss can come twice in a row.

| Boss | What it does | How the team beats it |
|---|---|---|
| Winter Storm Spirit | **Icicle Rain** (shadows show where), **Freezing Gust** (pushes bugs back unless blocked), **Whiteout** at low health | Tanks shield the team, then everyone cracks its ice armor |
| Autumn Wraith | **Leaf Cyclone**, **Vanish** into the leaves, **Acorn Drop** | Watch for rustling leaves (a Firefly's light helps), then strike |
| The Big Dog | **Pounce**, **Dig** (flings dirt), **Big Bark** (knocks bugs back) | Break its weak points on the paws and collar, and dodge the pounces |
| The Lawnmower | **Charge** in lines, **Suction**, **Debris Spray** | Stay out of its path; when it overheats, smash the engine cover |
| The Mega Chicken | **Egg Drop** (some eggs hatch into chicks), **Peck! Peck! Peck!** (three lunges), **Wing Storm** (blows bugs back), and a zigzag **rampage** once it is badly hurt | Keep moving after the first peck, stand aside from the wings, and clear the chicks |

Boss ratings, out of 10. Boss health should also scale with the number of players.

| Boss | Health | Speed | Damage |
|---|---|---|---|
| Winter Storm Spirit | 8 | 5 | 7 |
| Autumn Wraith | 7 | 8 | 6 |
| The Big Dog | 9 | 7 | 7 |
| The Lawnmower | 10 | 4 | 9 |
| The Mega Chicken | 8 | 8 | 7 |

## Bugs of each area

Three out of four bugs in an area are its own; the rest belong to the coming boss. The waves are the boss's bugs. Any of them rears up under a red "!" for about half a second before it bites, so there is time to step away.

In first person, arrows point to enemies out of view (red when about to bite), and the edges of the screen glow red when a big attack is about to land where you stand.

| Area | Common | Tougher | What they do |
|---|---|---|---|
| Flower Bed | Aphid | Bumblebee | Bumblebees leave you alone until hit |
| Ant Hill | Worker ant | Soldier ant | Go about in groups; hurt one and the others come |
| Sandbox | Sand hopper | Antlion | Hoppers pounce; antlions wait buried, then burst out |
| Pond | Water strider | Water boatman | Cross the water |
| Woodpile | Termite | Termite soldier | Go about in groups, like the ants |
| Vegetable Patch | Aphid, tomato hornworm | Stinkbug | Hornworms are slow and sturdy; stinkbugs burst into a stinging cloud |
| Picnic Table | Housefly | Cockroach | Fast, and the flies reach the table top |
| Potting Corner | Earwig | Jumping spider | Spiders pounce from a distance |

## Minions (draft)

Defeating minions in the gathering phase gives experience and loot.

- **Aphids:** weak and found in groups, for quick experience.
- **Beetle grubs:** tougher, and drop better loot.
- **Wasps:** rare flying enemies with the biggest rewards.

| Minion | Health | Speed | Damage | Experience |
|---|---|---|---|---|
| Aphid | 1 | 3 | 1 | Low |
| Beetle grub | 4 | 2 | 3 | Medium |
| Wasp | 3 | 8 | 5 | High |

The three above appear in every match. Each boss also brings its own minions:

| Boss | Minion | Health | Speed | Damage | Experience |
|---|---|---|---|---|---|
| Winter Storm Spirit | Snow flea | 2 | 7 | 2 | Low |
| Winter Storm Spirit | Ice mite | 4 | 3 | 4 | Medium |
| Autumn Wraith | Acorn weevil | 5 | 2 | 4 | Medium |
| Autumn Wraith | Leafcutter ant | 3 | 5 | 3 | Medium |
| The Big Dog | Flea | 2 | 9 | 2 | Low |
| The Big Dog | Tick | 5 | 2 | 5 | High |
| The Lawnmower | Angry ant | 3 | 6 | 4 | Medium |
| The Lawnmower | Grass-clipping crawler | 4 | 4 | 3 | Medium |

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
- **Jump:** every bug can jump (A, or Space). Rocks, twigs, border stones, the hose and the sandbox edge are solid: hop over them or go round. Pots, stems and mushrooms are too tall to jump. A bug in the air is missed by attacks that hit the ground.
- **Dodge:** every bug has a dodge roll. Nimble bugs like the Praying Mantis get fancier dodges (longer, briefly invulnerable, or with a counter). Heavy bugs like the Goliath Beetle get a short shoulder-shift.
- **Team combos:** different roles hit the same target in sequence, such as a Mantis strike, a tank shield, then a Firefly stun. The team gets a damage bonus and an on-screen callout.

**Scope:** no more new mechanics for now, so the tutorial stays short. The focus is on the bugs. Better mechanics can be added later.

## Tutorial

The game should have a tutorial, and it shouldn't be too long. It teaches the controls.

- A short tutorial level where each player practices moving, attacking, dodging and using their ultimate on a few practice aphids.
- Button prompts show on screen.

## Menus and polish

- **Character select:** two steps. Pick a bug (3D model, class and stat bars, reading one move at a time), then pick the extra move.
- **Pause menu:** includes controller settings.
- **Feedback:** simple sound effects and hit feedback, so combat doesn't feel flat.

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
| Rhino Beetle | Tank | 10 | 2 | 4 | Toughest, but slowest |
| Goliath Beetle | Tank | 9 | 3 | 5 | A bit less health, hits harder |
| Roly-Poly | Tank | 8 | 4 | 3.5 | Fastest tank, least health |
| Stag Beetle | Front liner | 6 | 7 | 8 | Sturdiest front liner, but slowest |
| Praying Mantis | Front liner | 5 | 10 | 9 | Fastest |
| Bombardier Beetle | Front liner | 4.5 | 7 | 9 | Fires boiling drops like a machine gun, but overheats |
| Firefly | Support | 3 | 6 | 5 | Fragile, but flies |
| Ladybug | Healer | 7 | 5 | 3 | Balanced healer |
| Honeybee | Healer | 6.5 | 6 | 3 | Quicker, a bit less health |
| Luna Moth | Healer | 7.5 | 4 | 2 | Sturdiest healer, but slowest |
| Spider | Support | 3.5 | 5 | 6 | Hits harder, moves slower |
| Dragonfly | Support | 2.5 | 7 | 4 | Fastest support, most fragile |

Healers and supports also get a healing or support rating, which makes up for their lower numbers above.

| Bug | Healing or support |
|---|---|
| Ladybug | Healing 9 |
| Honeybee | Healing 8 |
| Luna Moth | Healing 7 |
| Firefly | Support 8 |
| Spider | Support 7 |
| Dragonfly | Support 9 |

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
| Bombardier Beetle (gunner) | **Scald Burst:** one huge blast up close that shoves enemies away | **Steam Jet:** rockets off, leaving a burning cloud behind | **Boiling Point:** fires twice as fast without overheating, and every shot splashes |

### Supports (draft)

The Firefly's full kit is in its own section below.

| Support | First move (locked) | Second move (locked) | Ultimate |
|---|---|---|---|
| Firefly | **Glow Mark** | **Lantern Trail** | **Flash Nova** |
| Spider | **Silk Line:** yanks an aimed ally out of danger | **Sticky Shot:** slows an aimed enemy | **Web Trap:** a giant web that holds or slows everything in an area |
| Dragonfly | **Eagle Eye:** shows a boss's weak points to the whole team | **Air Lift:** carries an ally to safety | **Whirlwind:** pulls enemies into one spot so the team can hit them all |

### Combos

- Combos are mainly for front liners. Other roles can have them too.
- Players **unlock combos by leveling up**, and a short card shows how to do each one.

| Front liner | Combo | Result |
|---|---|---|
| Praying Mantis | Hit, hit, Scythe Slash | Spinning finisher |
| Praying Mantis | Poised Strike counter, then Scythe Slash | Lunging flurry |
| Praying Mantis | Dodge, then Scythe Slash | Flying scythe: a blade of wind that cuts a long line |
| Praying Mantis | Scythe Slash, hit, then Thousand Cuts | Grand finale: ends in a blast all around |
| Praying Mantis | Jump, then Scythe Slash in the air | Dive cut: crashes down and cuts all round |
| Stag Beetle | Hit, then Pincer Grab | Longer stun |
| Stag Beetle | Fling right after a grab | The thrown target explodes on impact |
| Stag Beetle | Fling, then Titan Throw | Avalanche: two more boulders |
| Bombardier Beetle | Six shots, then Scald Burst | Leaves a boiling puddle |
| Bombardier Beetle | Steam Jet, then Scald Burst | Superheated: double damage, longer reach |
| Bombardier Beetle | Scald Burst, then the ultimate | Boilover: a blast all round, and it lasts longer |

| Healer | Combo | Result |
|---|---|---|
| Ladybug | Hit, then Dewdrop Shot | Bonus pulse: also heals whoever is near |
| Ladybug | Hit, hit, Spot Spray | Sticky burst: sprays all around and stuns |
| Ladybug | Spot Spray, then Dewdrop Shot | Morning dew: leaves a healing puddle |
| Ladybug | Dewdrop Shot, then Lucky Spots | Lucky day: shields the team for 3 seconds |
| Ladybug | Dodge, then Dewdrop Shot | Quick rescue: also shields them and heals the Ladybug |
| Honeybee | Stinger Jab, then Honey Drop | Honey trap: the puddle also slows and stings enemies |
| Luna Moth | Wing Gust, then Moon Dust | Moonstorm: the cloud follows the moth and lasts longer |

Combos unlock at levels 2, 4, 6, 7 and 8. The pause menu lists them.

Other roles: tanks chain a hit into a block for a counter-bash, and healers land a hit then heal for a bonus pulse.

### Healers (draft)

| Healer | First move (locked) | Second move (locked) | Ultimate |
|---|---|---|---|
| Ladybug | **Dewdrop Shot:** an aimed heal for one ally, even far away | **Spot Spray:** a short cone of sticky droplets that damages and slows enemies | **Lucky Spots:** heals allies in a radius and revives downed ones (split below) |
| Honeybee | **Honey Drop:** leaves a puddle that heals anyone on the team standing in it | **Stinger Jab:** a quick close-range poke | **Hive Swarm:** bees follow allies, healing them and stinging enemies |
| Luna Moth | **Moon Dust:** puffs a cloud that heals over a few seconds | **Wing Gust:** blows enemies back | **Moonlight Veil:** a glowing dome where allies take less damage and slowly heal |

**Lucky Spots** splits its healing by the Ladybug's own HP:

- **Above half HP:** the healing goes to teammates, since the Ladybug is basically fine.
- **Below half HP:** the Ladybug heals itself more than its allies.

Suggestion, not yet decided: shift the split gradually as HP drops, instead of switching sharply at half.

### Firefly (airborne support)

A flying support that attacks from the air and helps the team, rather than healing or tanking.

- **Basic attack:** a quick bolt of light from the air.
- **Glow Mark** (locked): tags an enemy so it takes 50% more damage from the whole team. Marked enemies light up with a beam the whole team can see through anything, and an arrow points to them.
- **Lantern Trail** (locked): dashes through the air, leaving a glowing path that speeds up allies who touch it.
- **Flash Nova** (ultimate): a burst of light that stuns nearby enemies and briefly makes the team's attacks hit harder.
- **Flying:** dodges ground attacks but is weak to anti-air attacks.

## Ability ranges (draft)

Every ability has a limit, so nothing jumps across the whole map and play stays smooth. Distances are in bug lengths. For scale, the map is about 150 across and the boss arena about 30.

"Reach" is how far away it can be used, "radius" is the size of the area it covers, and "dash" is how far the bug moves.

| Bug | First move | Second move | Ultimate |
|---|---|---|---|
| Rhino Beetle | Horn Charge: dash 11 | Shell Guard: radius 2 | Stampede: dash 20 |
| Goliath Beetle | Ground Pound: radius 4 | Bulwark: width 5 | Titan Stance: radius 15 |
| Roly-Poly | Roll Over: dash 10 | Curl Up: radius 2 | Fortress Ball: dash 25 |
| Stag Beetle | Pincer Grab: reach 3 | Fling: reach 12 | Titan Throw: reach 18, radius 4 |
| Praying Mantis | Scythe Slash: reach 3 | Poised Strike: reach 3 | Thousand Cuts: reach 5 |
| Bombardier Beetle | Scald Burst: 7 | Steam Jet: dash 9 | Boiling Point: self only |
| Ladybug | Dewdrop Shot: reach 30 | Spot Spray: reach 6 | Lucky Spots: radius 12 |
| Honeybee | Honey Drop: reach 12, radius 4 | Stinger Jab: reach 3 | Hive Swarm: radius 10 |
| Luna Moth | Moon Dust: reach 10, radius 5 | Wing Gust: reach 8 | Moonlight Veil: radius 8 |
| Firefly | Glow Mark: reach 20 | Lantern Trail: dash 12 | Flash Nova: radius 10 |
| Spider | Silk Line: reach 15 | Sticky Shot: reach 15 | Web Trap: reach 15, radius 8 |
| Dragonfly | Eagle Eye: reach 30 | Air Lift: reach 5, carries 15 | Whirlwind: reach 15, radius 7 |

## Voice lines

Bugs say lines that match what they are doing, such as using an ultimate, reviving a friend or getting low on health.

- Only one bug talks at a time.
- Each moment has a few different lines, with a short wait between them.
- Subtitles show on that player's part of the split screen.

Sample lines (draft):

| Bug | When | Line |
|---|---|---|
| Rhino Beetle | Stampede | "Out of my way!" |
| Goliath Beetle | Titan Stance | "Eyes on me, big guy." |
| Roly-Poly | Fortress Ball | "All aboard!" |
| Praying Mantis | Thousand Cuts | "Hold still. This won't take long." |
| Stag Beetle | Titan Throw | "Catch!" |
| Bombardier Beetle | Using its ultimate | "Ready, aim... boil!" |
| Ladybug | Reviving a friend | "Up you get. Lucky you." |
| Honeybee | Healing | "Sweet relief, coming up!" |
| Luna Moth | Moonlight Veil | "Rest in the glow." |
| Firefly | Glow Mark | "Found you!" |
| Spider | Web Trap | "Stick around." |
| Dragonfly | Eagle Eye | "Weak spot, right there!" |

## Scoring

At the end, the game shows how many points each player got.

- One point system where useful actions earn points, so support players can compete with damage dealers.
- Tracks damage, and also teamwork such as healing and assists.
- Each class scores best for its own job. Front liners do about twice the damage of tanks and healers; tanks earn triple points for what they block; healing is worth a point and a quarter each.
- Also: 60 for an assist, 200 for a revive, 25 for a combo, and a little for each ability used (more for supports).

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

## Build choices (first playable)

Choices made while building, where the notes above left something open. Any of them can be changed. Where possible they follow Kirby Air Ride's City Trial (free roaming, stat pickups, surprise events before a finale) and MOBAs (levels, cooldowns, clear roles, telegraphed attacks).

**Basics**

- Title: **Booker's Bug Bash**.
- The gathering phase is 6 minutes by default. The title screen offers 1, 5, 6 or 7.
- The title screen also offers Easy, Medium and Hard. Medium is the default.
- Two players can pick the same bug.
- Each player picks first or third person on the select screen, and can change it in the pause menu. First person still shows rolling up and being down from outside.
- Controls are listed in the [README](README.md).
- Shared moves: **Pebble Toss** (ranged hit), **Second Wind** (self heal), **Quick Legs** (speed burst).
- Each bug's ultimate is locked.
- Ultimates have no cooldown. They need a full charge bar, filled by dealing damage (1,800 from empty), healing (600) or tanking hits (600), plus a slow trickle (150 seconds). Being stronger doesn't fill it faster, and it never takes less than 35 seconds (26 with the Stink Baron's bonus). The charge carries into the boss fight.
- Every ultimate has its own animation themed on the bug.

**Numbers**

- Health is 60 + 20 x the health rating. Speed is 3.8 + 0.42 x the speed rating.
- Levels go to 8. Each adds 7% power and health and shortens cooldowns by 3%.
- Healing grows slower than damage, and healing the same bug over and over does less each time, down to half, until it has had a rest. So a healer saves a team that dodges, but can't carry one that stands in every attack.
- Nearby teammates share 70% of experience, so healers keep up.
- Boss health is rating x 800, and each extra player adds 320% of that, 45% more damage and 12% shorter waits. It also grows with the team's power, and boss damage with 70% of the team's extra health, so a maxed team still gets a real fight. A team of only healers meets a smaller boss.
- A boss gets angry at half health, and calls its bugs for help at two thirds and one third.
- About half of a boss's attacks aim where a bug is heading. Warnings are 20% shorter on Medium and 32% shorter on Hard. Below 60% health each attack is followed by an aftershock to jump over.
- Minions grow through the gathering phase, up to 80% more health and 70% more damage, and chase fast enough to catch a bug that only walks away.
- Tanks take 30% less damage from bosses, and a boss hit gives a 0.6 second breather.
- The tank dodge is a shove that knocks small enemies aside. Horn Charge and Roll Over stop against a boss.
- Bosses swat anyone who stays close, on top of their special attacks.

**Gathering phase (City Trial inspired)**

- The coming boss is hinted at as the match starts, and its minions appear in the yard.
- A wave arrives every 55 seconds. Clearing it gives everyone a power-up.
- Power-ups can be saved, up to 3: Nectar (heals 60%), Bottle Cap (shield), Sugar Rush (cooldowns ready and faster).
- Each area restocks its breakables through the match. Four stat patches raise power, cooldown speed, health or movement. It takes 30 of one kind to fill its bar, so nobody fills them all early.
- An event about every 100 seconds, so about three a match. None repeats until all eighteen have been, even across matches: nectar rain, a golden beetle, a feast, falling fruit, fog, giant bugs, a springy lawn, a jackpot, a race, buried treasure, double experience, and:

| Event | What happens |
|---|---|
| Ant parade | Ants march by in single file, each carrying a prize |
| Sprinkler | Three jets of water sweep round. Jump them: every third jump pays |
| Wisps | Glowing wisps drift about. Each one charges the ultimate |
| Hungry bird | A beak comes down where bugs are heading. Hide under something, or dodge and take what it dug up |
| Wanted | A giant outlaw is marked. Beat it in time for a charm and more |
| Tiny bugs | Everyone is small, quick and harder to hurt |
| Hold the hill | Standing in the ring pays out every 5 seconds, and brings more bugs |

- **Camps** can be taken alone or together. One guardian at a time digs in, in one of eight areas. It is only as tough as whoever came to fight it, so a bug by itself meets a smaller fight than a full team. Hits count as long as somebody is inside its ring, and computer teammates try to stay in it. A guardian grows with the team's power too, calls for help three times, and below half health follows each slam with another. Beating it gives everyone a bonus for the rest of the match, boss included:

| Camp | Guardian | Bonus |
|---|---|---|
| The Ant Hill | Ant Queen | 15% more damage and healing |
| The Sandbox | Sand King | 20% more health |
| The Pond | Pond Captain | 10% faster |
| The Picnic Table | Roach Boss | 12% shorter cooldowns |
| The Potting Corner | Old Eight-Eyes | 15% less damage taken |
| The Flower Bed | Bumble Queen | health slowly comes back |
| The Vegetable Patch | Stink Baron | ultimates charge 35% faster |
| The Woodpile | Termite King | 15% more damage to the boss |

- **Charms** change how a bug plays. Each bug can hold one of each: Ember Pepper (every 4th basic attack explodes), Frost Flake (moves chill what is near), Echo Shell (every 3rd move is ready again), Magnifying Lens (moves reach 30% further), Amber Drop (moves last 50% longer), Spring Seed (jump again in the air), Thorn Coat (hurts attackers), Mosquito Fang (heals from hits), Lodestone (pulls pickups in), Static Fuzz (dodging shocks what is close). They come from high places, tough breakables and the golden beetle.
- **Legendary weapons** are built from three parts, like the legendary machines in City Trial. The Sunlance fires a beam through everything; the Thundermaul calls down lightning and stuns. Parts sit on high places or inside tough breakables, marked by a column of light. Each bug builds its own, and only one. A part comes back after about 20 seconds while anyone still needs it.
- Sandbox mounds hide a stat patch and a power-up.

**Combat (MOBA inspired)**

- Attacks are marked on the ground before they land.
- Boss weak points crack fastest from combos and while revealed. Breaking one slows the boss and makes it take more damage.
- A team combo is different roles hitting the boss within 4 seconds: +30% damage for a short time.
- Tank combo: basic attack, then the block. Healer combo: basic attack, then the first move. Combos unlock at levels 2, 4, 6, 7 and 8.
- Lucky Spots shifts its split gradually as the Ladybug loses health.
- The Autumn Wraith can be beaten without a Firefly.

**Downed players**

- In the gathering phase a bug gets back up after 8 seconds.
- In the boss fight a friend has to revive it. A solo player gets one free recovery.

**Polish**

- All art, sounds and music are made in code.
- Each season has its own looping track: spring is flute and pizzicato, summer steel pan and guitar, autumn a monster party with rattling bones, winter Carol of the Bells all through the match, with a slow jazz waltz on the menus. Drums and low strings join in at camps and bosses, and the music dips under sound effects.
- Voice lines are subtitles with a chirp, three per bug. There are no recorded voices.
- "Moth" became **Moth to a Flame**, given to whoever was downed most.

**Not built yet**

- Flower stems and leaves can't be climbed.
- The water blocks every bug, flying ones included.

## Open questions

- What is the game called?
- Is the home being defended the bugs' own colony, the house, or both?
- How do abilities map to controller buttons?
- What abilities are in the shared set, and how many are there?
- Is each bug's ultimate locked, or can players choose it?
