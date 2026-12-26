# Mario Villager Game

A third-person 3D gem-collecting arena game built with **Godot 4.8** (Compatibility renderer, Intel-Mac friendly) and **100% Blender-modeled assets** generated headless from Python scripts.

Run around a walled arena collecting 12 spinning gems (two rare violet ones score double) while a fire-breathing dragon hovers after you — dodge the lava pit, ride the moving platforms, and admire the little town of houses, a tower, and wandering villagers circling the arena.

## Controls

| Input | Action |
|---|---|
| WASD | Move |
| Mouse | Look (spring-arm camera) |
| Space | Jump (coyote time + input buffering); press again in mid-air for a double jump |
| Shift | Sprint |
| R | Restart run |
| Esc | Release mouse |

## Features

- **Player**: original low-poly Mario-style plumber, fully procedurally animated (walk cycle, sprint lean, jump pose — no AnimationPlayer); one extra mid-air jump with a puff
- **Enemy**: fire-breathing dragon (joint-pivot Blender model, hover-follow AI, telegraphed fireballs); hits cost a gem and a respawn
- **Hazards & platforms**: red-glowing lava pit (touch = respawn + screen flash), a moving ferry platform across it, and a vertical lift up to the west high platform
- **Gems**: 12 pickups — two rare big violet gems on the tall structures score 2 points each, the rest score 1 (HUD shows gems, timer, best time and score)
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

## Web build

One-time setup: install the 4.8 export templates (Editor → *Manage Export Templates*, or unzip `templates/web_*.zip` from the 4.8-stable `.tpz` into `~/Library/Application Support/Godot/export_templates/4.8.stable/`). The repo ships an `export_presets.cfg` with a single-threaded "Web" preset (no SharedArrayBuffer → runs on any static host).

```sh
mkdir -p build/web   # CLI export does not create nested folders
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path . --export-release "Web" build/web/index.html
python3 tools/serve_web.py   # serves build/web at http://127.0.0.1:8060 and opens the browser
```

`tools/serve_web.py` is vendored from Godot's `platform/web/serve.py` (default root patched to `build/web`); it adds the COOP/COEP headers the engine wants, so the build also works if thread support is ever enabled in the preset. `build/` is gitignored.

## Docs

- `ROADMAP.md` — phase plan (what's done, what's next)
- `PROGRESS.md` — session handoff: constants, verification recipe, gotchas
