# Stick Powers

A stick-figure fighting game with super powers, built with Godot 4.4 (GDScript) and exported for the web.

## Layout

- `godot/` — the Godot project (source of truth). Never hand-edit `game/`.
- `game/` — the Web export output plus `serve.py`, the static server for port 12000.

## Files

- `godot/main.gd` — phase machine (title, countdown, fight, wave clear, game over), waves, projectiles, thunder/meteor powers, background art, input map.
- `godot/fighter.gd` — one stick fighter class used by both player and AI: physics, attacks, block, dash, powers, pose animation and `_draw()` stick rendering.
- `godot/fireball.gd`, `godot/effects.gd` — projectile and particle/lightning/meteor effects.
- `godot/hud.gd` — health/energy bars, power boxes, combo, title and game-over screens.

## Build and serve

```bash
GODOT=/home/openhands/.cache/godot-editor/4.4.1/Godot_v4.4.1-stable_linux.x86_64
"$GODOT" --headless --path godot --import > /tmp/godot-import.log 2>&1
"$GODOT" --headless --path godot --export-release Web ../game/index.html
nohup python3 game/serve.py --bind 0.0.0.0 > /tmp/game-server.log 2>&1 &
```

The export still succeeds when a script fails to parse, which silently yields a blank page: always grep the output for `SCRIPT ERROR`.

## Gameplay

Player: A/D move, W jump, S block, J punch, K kick, Shift dash, Q fireball (30 energy), E thunder (45), F meteor storm (100). Energy regenerates over time and on landing hits. Endless waves: each enemy is tougher, the player heals 30 between waves.

## Notes

- Keep the Compatibility renderer, single-thread Web export and the 800x600 `canvas_items` stretch from `project.godot` / `export_presets.cfg`; the Web player supports nothing else.
- Verify gameplay changes headlessly with a `SceneTree` script run through `"$GODOT" --headless --path godot --script res://<file>.gd`, then delete it.
