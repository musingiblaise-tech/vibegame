# Stick Powers

A stick-figure fighting game with super powers, built with Godot 4.4 (GDScript) and exported for the web.

## Layout

- `godot/` — the Godot project (source of truth). Never hand-edit `game/`.
- `game/` — the Web export output plus `serve.py`, the static server for port 12000.

## Files

- `godot/main.gd` — modes (solo waves / 2-player versus), phase machine, waves and bosses, lightning scheduling, projectiles, weapon pickups, background art, input map.
- `godot/fighter.gd` — one stick fighter class used by both players and the AI: physics, attacks, block, dash, three powers, weapon-specific attack profiles and `_draw()` stick rendering. `act` selects the input prefix (`p_` / `p2_`).
- `godot/fireball.gd`, `godot/arrow.gd`, `godot/effects.gd` — projectiles and particle/lightning effects.
- `godot/pickup.gd` — floating weapon pickup drawn in the arena (sword / spear / bow).
- `godot/hud.gd` — health/energy bars, weapon label, compact power icons, rounds, title and game-over screens.

## Build and serve

```bash
GODOT=/home/openhands/.cache/godot-editor/4.4.1/Godot_v4.4.1-stable_linux.x86_64
"$GODOT" --headless --path godot --import > /tmp/godot-import.log 2>&1
"$GODOT" --headless --path godot --export-release Web ../game/index.html
nohup python3 game/serve.py --bind 0.0.0.0 > /tmp/game-server.log 2>&1 &
```

The export still succeeds when a script fails to parse, which silently yields a blank page: always grep the output for `SCRIPT ERROR`.

## Gameplay

Solo waves: player 1 fights endless rivals, one boss every fifth wave (bigger, purple, crowned, knockback resistant). 2-player versus: best of three rounds on one keyboard.

Powers (both players, three only): fireball (30 energy, travelling projectile), lightning (45, telegraphed strike at the rival's feet), super speed (35, 2.6s of double movement and attack speed with an afterimage trail). Energy regenerates over time and on landing hits.

Weapons: sword, spear and bow drop into the arena as floating pickups (one per solo wave, two per versus round, and the rival drops whatever it was holding when it dies). Walking over one replaces your fists; the same punch/kick keys then use the weapon. Sword is fast and strong at close range, spear thrusts from far away, bow fires arrows (light or heavy) with knockback. The AI shoots from range when it holds a bow.

Weapon upgrades (solo only): the player's weapon level rises at waves 5, 10, 15 and 20, up to level V. Each level adds 22% damage, 7% reach and 6% shorter windup to whatever the player holds, fists included. Upgraded hands carry a gold aura, the HUD shows the roman numeral and the next upgrade wave, and a banner flashes when the level rises. Versus rounds always start at level I.

P1: A/D move, W jump, S block, J punch, K kick, Shift dash, Q/E/R powers. P2: arrows, `.` punch, `/` kick, `,` dash, `;`/`'`/`[` powers, plus numpad 4/5/6 for the same three powers.

Touch: on a touchscreen (or with `?touch=1` in the URL) the game draws on-screen buttons for player 1 instead of the Q/E/R key boxes, and the title screen switches to tap wording. `hud.gd` owns the whole touch layer: `TOUCH_BTNS` holds the circle centres, radii and action names, `_unhandled_input` maps multi-touch presses to `Input.action_press/release`, and taps on one-shot actions linger `TOUCH_LINGER` seconds so the fighter's `is_action_just_pressed` sees them. Movement buttons can be slid across. Player 2 stays keyboard-only.

## Notes

- Keep the Compatibility renderer, single-thread Web export and the 800x600 `canvas_items` stretch from `project.godot` / `export_presets.cfg`; the Web player supports nothing else.
- Verify gameplay changes headlessly with a `SceneTree` script run through `"$GODOT" --headless --path godot --script res://<file>.gd`, then delete it.
