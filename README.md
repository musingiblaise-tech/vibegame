# Stick Powers

A stick-figure fighting game with super powers. Built with Godot 4.4 (GDScript), exported for the web, plays on a computer, a phone or a gamepad.

Solo mode is endless waves of rivals with a boss every fifth wave. Two-player mode is a best-of-three duel on one keyboard. Everything is drawn with code — there are no image or audio files in the project: the fighters, arenas, effects, sound effects and the music loop are all generated at runtime.

## Play

The web build lives in `game/`. Serve it with any static file server:

```bash
python3 game/serve.py --bind 0.0.0.0    # http://localhost:12000
```

Add `?touch=1` to the URL to force the on-screen touch controls on a desktop browser.

## Controls

| Action | Player 1 | Player 2 | Gamepad |
| --- | --- | --- | --- |
| Move | `A` / `D` | `←` / `→` | left stick, d-pad |
| Jump | `W` | `↑` | A |
| Block | `S` | `↓` | LB |
| Punch | `J` | `.` | X |
| Kick | `K` | `/` | B |
| Dash | `Shift` | `,` | RB |
| Fireball (30) | `Q` | `;` | RT |
| Lightning (45) | `E` | `'` | LT |
| Super speed (35) | `R` | `[` | Y |

`Esc` or `P` pauses, `F11` toggles fullscreen, `M` mutes, and gamepad Start pauses too. On a touchscreen the game draws movement, jump, attack, block, dash and power buttons plus a pause button, and the title screen switches to tap wording.

## What is in the game

- Three powers only: fireball, lightning, super speed. They cost energy that regenerates over time and when you land hits.
- Three weapons that drop into the arena — sword, spear, bow with arrows. Walk over one to take it; the rival drops what it was holding when it dies.
- Weapon upgrades every five waves up to level V in solo mode.
- Boss waves every fifth wave: bigger, purple, crowned and harder to knock back.
- Health and energy orbs drop from fallen rivals so a bad wave has a comeback.
- Squash-and-stretch stick animation, hit sparks, screen shake, lightning telegraphs and combo text.
- Procedural audio: a punchy set of effects for hits, blocks, casts, pickups and KOs, plus a dark bass-and-drums loop.
- Pause menu with resume, restart, back to title, sound on/off and fullscreen.
- Best score persisted in `user://stick_powers.cfg`, end-of-run stats (waves, kills, best combo, damage, powers, time) and a NEW BEST flash.
- Installable PWA with an offline page, themed to match the game, locked to landscape.

## Layout

```
godot/    the Godot project — the source of truth
game/     Web export output plus serve.py, the static server for port 12000
```

## Build

Requires Godot 4.4 with the Web export templates installed.

```bash
GODOT=/path/to/Godot_v4.4.1-stable_linux.x86_64
"$GODOT" --headless --path godot --import
"$GODOT" --headless --path godot --export-release Web ../game/index.html
```

The export still succeeds when a script fails to parse, and a parse error only shows up as a blank page — always check the output for `SCRIPT ERROR`.

## Notes

- Compatibility renderer, single-threaded web export and the 800x600 `canvas_items` stretch are required by the web player.
- If the browser drops the WebGL context (GPU reset, low memory, many game tabs), the engine's blocking alert is replaced by a GRAPHICS RESTART overlay that reloads the page; see `godot/web_recovery.gd`. Two losses within 20 seconds change the overlay to a manual RELOAD with a hint, so it cannot fall into a reload loop.
- The page itself comes from `godot/shell.html` (`html/custom_html_shell` in the export preset). It replaces the engine's terse "features required to run Godot projects are missing" notice with a WEBGL2 IS OFF screen that names the browser settings to change and offers a RETRY button. Godot 4 has no WebGL1 path, so a browser without WebGL2 cannot run the game at all. Add `?nowebgl=1` to the URL to preview that screen on a machine that does have WebGL2.
- `AGENTS.md` documents the code structure and the gameplay tuning rules.
