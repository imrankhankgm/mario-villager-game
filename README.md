# Mario Villager Game

A third-person 3D gem-collecting arena game built with **Godot 4.8** (Compatibility renderer, Intel-Mac friendly) and **100% Blender-modeled assets** generated headless from Python scripts.

Run around a walled arena collecting 12 spinning gems while a fire-breathing dragon hovers after you — beyond the walls, a little town of houses, a tower, and wandering villagers circles the arena.

## Controls

| Input | Action |
|---|---|
| WASD | Move |
| Mouse | Look (spring-arm camera) |
| Space | Jump (coyote time + input buffering) |
| Shift | Sprint |
| R | Restart run |
| Esc | Release mouse |

## Features

- **Player**: original low-poly Mario-style plumber, fully procedurally animated (walk cycle, sprint lean, jump pose — no AnimationPlayer)
- **Enemy**: fire-breathing dragon (joint-pivot Blender model, hover-follow AI, telegraphed fireballs); hits cost a gem and a respawn
- **Town**: houses, apartment tower, and 6 villagers wandering an embankment ring outside the arena
- **Feel**: procedural SFX (gem ding, jump, footsteps, fanfare), pickup bursts, run timer + persistent best time
- **Lighting**: ProceduralSky + sun with tuned sky-ambient fill (no SDFGI — Compatibility renderer on Intel Mac)

## Assets & tooling

All 3D models are reproducible from headless Blender generators:

```sh
"/Applications/Blender.app/Contents/MacOS/Blender" --background --python tools/make_assets.py   # arena props, mario
"/Applications/Blender.app/Contents/MacOS/Blender" --background --python tools/make_dragon.py   # dragon
"/Applications/Blender.app/Contents/MacOS/Blender" --background --python tools/make_town.py     # houses, tower, villagers
```

After regenerating GLBs: `Godot --headless --path . --import`. Verify runs with `--quit-after` headless passes and windowed screenshot scripts (see `PROGRESS.md`).

## Docs

- `ROADMAP.md` — phase plan (what's done, what's next)
- `PROGRESS.md` — session handoff: constants, verification recipe, gotchas
