# Booker's Bug Bash

Co-op bug game for 1 to 4 players in split screen, made in Godot 4. Design notes are in [GAME_DESIGN.md](GAME_DESIGN.md).

## Run

```powershell
godot --path .
```

For a quick trial with a short gathering phase (in seconds):

```powershell
godot --path . -- --prep=60
```

Add `--boss=winter`, `autumn`, `dog`, `mower` or `chicken` to choose the boss, and with it the season:

```
godot --path . -- --boss=winter
```

Press A on a controller (or Enter on the keyboard) to join.

## Controls

| Action | Controller | Keyboard |
|---|---|---|
| Move / camera | Left stick / right stick | WASD / arrows |
| Basic attack | X (hold) | J |
| First move / second move | RB / LB | K / L |
| Shared move | RT | U |
| Ultimate | Y | I |
| Jump | A | Space |
| Dodge | B | Shift |
| Use saved power-up | LT | Q |
| Use a legendary weapon | R3 (right stick click) or D-pad up | F |
| Climb ivy | Walk into it, A to spring off | Walk into it, Space |
| Revive (hold) / hop on the Roly-Poly | A | E |
| Pause | Start | Esc |
| First or third person (character select) | X | J |

One player can use the keyboard.

Short of friends? Press Y (I on the keyboard) while choosing bugs to add up to three computer teammates. Player 1 picks their bugs after their own.

## Tests

Run from this folder. The test parts are independent and can run side by side.

```powershell
godot --headless --path . --fixed-fps 60 --script res://tests/smoke.gd -- --part=bugs
```

Use `--part=bosses` or `--part=rules` for the others, or leave `-- --part=...` off to run everything.

Screenshots of the models and screens, saved to `%APPDATA%\Godot\app_userdata\Booker's Bug Bash\shots` (add `-- --out=C:/some/folder` to choose another place):

```powershell
godot --path . --resolution 1600x900 --script res://tests/screenshots.gd
```

## Sounds

Every sound is built in code from materials such as shell, wood, water, wings and engines. `tools/sound_book.gd` lists them all with their recipes. After changing one, remake the files in `sounds/`:

```
godot --headless --path . --script res://tools/make_sounds.gd
```

## Music

Each season has a track (winter has two) in two layers, calm and battle, written out in `tools/score.gd` and played by the instruments in `tools/band.gd`. After changing one, remake it:

```
godot --headless --path . --script res://tools/make_music.gd -- spring
```
