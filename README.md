# Angry Silvan

A slingshot physics game made with **Godot 4.7**. The Grumblebugs stole the berry stash. Fling
the birds at their wobbly forts and pop every last bug!

## The birds

| Bird | Who | Power (tap / press fire mid-air) |
|------|-----|----------------------------------|
| **Silvan** | The baby bird. Small, fluffy (still wearing his eggshell) and ANGRY. | **Tantrum Dash**: rockets forward and punches through stone |
| **Ulises** | The funny, loud one. Big laugh, bigger beak. | **Ha-Ha Blast**: laughs so loud that everything nearby flies |
| **Emilia** | The smart one: glasses, a wizard hat and a spellbook. | **Triple Spell**: splits into three magic copies |
| **Pipo** | The bouncy one: spring legs and a propeller beanie. | **Boing Bounce**: turns into a rubber ball that speeds up off everything it hits |
| **Luna** | The sleepy owl in a nightcap. | **Whirlwind**: spins a tornado that sucks blocks and bugs in, then flings them out |

The villains are the **Grumblebugs**: plain, helmeted, and their crowned King.

## Gameplay

- 17 levels: wood, ice, stone, exploding boom crates, hilltop plateaus, bridges, towers and the
  King's fortresses
- Six places to play in: meadow, autumn forest, desert canyon, snowy peaks, sunset and moonlit night,
  each with its own sky, lighting, mountains, trees, ground and wildlife (butterflies, fireflies,
  tumbleweeds, falling leaves or snow)
- Physics destruction: blocks crack where they're hit and break into tumbling fragments; explosions
  roll into fireballs and smoke and leave scorch marks; dust waves along the ground, comic POP! and
  KABOOM! words, combos for quick pops, and a slow-motion close-up on the last Grumblebug
- Score popups, 1-3 stars per level, a bonus for every unused bird, saved progress and unlockable levels
- Smooth camera: eases in and out of every move (spring-damped pan, slower zoom), looks ahead of the
  bird in flight, and shakes and kicks along big hits. Parallax layers with aerial haze and contact
  shadows give a 2.5D look. All art and sound are generated procedurally (no asset files).

## Controls

Keyboard is the default. A mouse/touch and any gamepad also work (same device support as PJ-Racing).

| Action | Mouse / touch | Keyboard | Gamepad (SDL / PS layout) |
|--------|---------------|----------|---------------------------|
| Aim | drag (direction) | arrows or WASD (up/left = higher) | D-pad or left stick |
| Power | drag further back | **hold** Space / Enter / E | **hold** Cross (A) or R1 |
| Fire | release | release | release |
| Use the bird's power | click / tap | Space / Enter / E | Cross (A) or R1 |
| Restart level | Retry button | R | Triangle (Y) or Select |
| Back to levels | Levels button | Esc / Backspace | Circle (B) or Start |
| Fullscreen | | F11 | |

Holding longer stretches the band further. Keep holding at full stretch (or keep the mouse at
full stretch) to overcharge for up to +16% speed: the ring around the bird turns red and it says
MAX POWER. With the keyboard, the faint dotted line shows where your last power would land.

## Build script

Everything goes through `build.sh` (Godot comes from [mise](https://mise.jdx.dev), see `mise.toml`):

```bash
./build.sh setup       # install Godot 4.7.2 via mise + import the project
./build.sh run         # play (default); e.g. ./build.sh run -- --level 4
./build.sh editor      # open the Godot editor
./build.sh check       # headless smoke test: screens, audio, gamepad/keyboard input, every level on autopilot
./build.sh export      # standalone Linux binary -> build/pj-angry-silvan.x86_64
./build.sh install     # export + install for this user (~/.local: app menu entry + `pj-angry-silvan` command)
./build.sh uninstall   # remove the user install
./build.sh clean       # remove caches and build output
```

The same jobs are also available as mise tasks: `mise run run`, `mise run check`, `mise run install`, ...

Dev helper: `godot --path . --disable-vsync --script res://tools/shot.gd -- /tmp/shot 60,120 --level 1 --auto`
renders offscreen screenshots at the given frames (the autopilot plays when you pass `--auto`).
`--disable-vsync` matters when the window is hidden: the compositor otherwise throttles it to ~1 fps.

## Project layout

```
src/main.gd            screen manager + test modes (--autotest, --input-test, --level N [--auto])
src/autoload/          Game (progress, theme), Sfx (synthesized sounds), Controls (input map)
src/game/level.gd      slingshot, camera director, scoring, win/lose, HUD, autopilot
src/game/levels.gd     level data (blocks, bugs, rocks)
src/game/bird.gd       birds + powers
src/game/block.gd      wood / ice / stone / boom blocks
src/game/enemy.gd      Grumblebugs
src/game/art.gd        procedural character drawings
src/game/themes.gd     scene themes (palettes, lighting tint, props, critters)
src/game/{sky,backdrop,ambient,shadows,terrain,sling}.gd   scenery
src/game/{shards,impact,ring}.gd   debris, smoke, fireballs, scorch marks, impact bursts
src/ui/                title, level select, star rating
```
