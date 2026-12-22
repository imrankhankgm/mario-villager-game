# Gem Rush 3D — Session Handoff

Last updated: session 2 (dragon enemy + town surroundings). Feature commit: `31daa9f`.
GitHub: **https://github.com/imrankhankgm/mario-villager-game** (public, branch `main`, remote `origin` wired up; `credential.helper=osxkeychain` set in this repo so pushes just work).
Read this + `ROADMAP.md` before continuing. Work style the user expects: **one roadmap point at a time**, visual/behavioral verification before moving on, casual balance tweaks via constants.

## What session 2 shipped

1. **Fire-breathing dragon enemy** (replaces the roadmap's "Spiker" idea)
   - Model: `tools/make_dragon.py` → `assets/dragon.glb` — primitives, separate pivots `Head`, `Jaw`, `WingL`, `WingR`, `Tail` + `Mouth` spawn marker. Wings are flat thin-cube panels (yaw-only rotations); rotated cones read as crossed planks — don't go back to cones.
   - AI: `dragon.gd` — hover-follow, flap/tail/jaw animation, telegraphed fireball spitting (jaw open + mouth flame ~0.9s before the shot).
   - Penalty: touch (radius 1.45) or fireball = respawn at `PLAYER_SPAWN` (0,1,14) + scatter 1 collected gem + `dragon_invuln = 3.0` in `main.gd`.
   - Balance (top of `dragon.gd`, tuned once after user said "always hits me"): `SPEED 3.6`, `STOP_DIST 4.6`, `ATTACK_RANGE 10`, `SPIT_INTERVAL 5.0`, `TELEGRAPH_TIME 0.9`, `FIREBALL_SPEED 10`, `AIM_LEAD 0.12`, `AIM_SPREAD 0.7`.
2. **Town surroundings** (user: "instead of empty surround … cool looking buildings or houses and characters")
   - Models: `tools/make_town.py` → `house_a.glb`, `house_b.glb`, `tower.glb`, `person_a/b/c.glb` (villagers have `ArmL/R`, `LegL/R`, `Head` pivots).
   - World: outer 300×300 ground, 0.7m-high dirt embankment ring (centreline ±26.5), buildings at dist 34–40 facing centre, 6 villagers.
   - `person.gd`: villagers walk **along the ring perimeter** (parametric `s` position, stretch targets 25–90m ahead, random direction). Straight-line moves between ring targets cut across the grass — do not revert.
3. **Visibility + lighting fixes** (both were screenshot-forced):
   - Walls lowered 2.0 → **1.6m**: player eye line is 1.6m, so a 2m wall hid everything ground-level outside. 1.6m still contains the player (jump apex ≈ 1.4m, discrete physics samples ≈1.39m max).
   - Embankment 0.7m so villagers read waist-up over the wall top.
   - `main.tscn` Environment: `ambient_light_source = 2` (sky) + `ambient_light_energy = 0.3`. Source was previously default-disabled → every sun-facing-away face rendered **pure black** (ugly void band on the wall). 0.9 looked flat/cartoonish (user complained); 0.3 keeps sun contrast. Sun `light_energy = 1.3`.

## Key numbers

| Thing | Value |
|---|---|
| Player | walk 7.0 / sprint 11.0, jump 8.0 / gravity 22.0 (apex ~1.4m), eye 1.6m |
| Arena | 40×40, walls ±20 at 1.6m tall |
| Town ring | embankment top y=0.7, centreline ±26.5, buildings 34–40 |
| Dragon spawn | (−11, 3, −11); hit → spawn (0,1,14) |
| Lighting | sun 1.3, ambient sky source energy 0.3, tonemap 3 |

## Verify cheaply (established recipe)

```sh
# after changing a tools/*.py generator:
"/Applications/Blender.app/Contents/MacOS/Blender" --background --python tools/make_town.py
# after changing GLBs or .tscn:
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path . --import
# error check (expect 0 ERROR lines):
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path . --quit-after 300 2>&1 | grep -cE "ERROR"
# windowed screenshot (temp res://shot_tmp.gd extends SceneTree; DELETE script + png after):
"/Applications/Godot.app/Contents/MacOS/Godot" --path . --script res://shot_tmp.gd
```

Screenshot lessons: aim the debug camera at a **real actor** (e.g. find a villager node, stand the camera at player eye height 1.6m inside the arena and look at them) — "node exists" checks passed while the feature was geometrically invisible. Note the player model stands at spawn and will appear in eye-level shots; that's the player, not an NPC.

## Gotchas that cost time this session

- `get_tree().current_scene` is **null** under a `--script` SceneTree harness → parent spawned projectiles to `get_parent()` with `get_tree().root` fallback.
- Facing convention: town/dragon/villager models face Blender **+Y** → Godot **−Z**, so `look_at` works with no rotation. (`mario.glb` faces the other way and carries a 180° Y rotation in its scene transform.) Verify facing with a dot-product smoke test, not by eye alone.
- Unseeded `randf()` in `main.gd` town placement → the building layout varies per run. Fine, but don't be surprised by screenshot differences.
- macOS has no GNU `timeout`; use Godot's `--quit-after N`.

## Web export (setup session)

- `export_presets.cfg`: one "Web" preset, **thread support OFF** (`variant/thread_support=false` → `web_nothreads_release.zip`; runs on any static host, no COOP/COEP needed), export path `build/web/index.html`. `build/` gitignored.
- Templates live in `~/Library/Application Support/Godot/export_templates/4.8.stable/` (web zips extracted from the 4.8-stable `.tpz`; the editor's *Manage Export Templates* installs the same files).
- Build: `mkdir -p build/web && Godot --headless --path . --export-release "Web" build/web/index.html` — **the CLI export fails if the output folder doesn't exist** (the editor UI creates it via the folder picker, CLI doesn't).
- Serve: `python3 tools/serve_web.py` (vendored Godot `platform/web/serve.py`, default root `build/web`, port 8060, opens browser; `-n` to skip).
- Verified 2026-12-23: headless Chrome + SwiftShader, real-time CDP screenshot shows the arena running (HUD 0/12 gems, timer, dragon, town, shadows). Console: engine v4.8, WebGL2 Compatibility renderer, "single-threaded, no GDExtension" — only exception is the expected pointer-lock refusal without a user gesture.
- Gotcha: the OpenCode **in-app browser has no WebGL2** — it always shows "WebGL2 missing" for Godot web builds. Don't use it to verify; use headless Chrome with `--use-angle=swiftshader --enable-unsafe-swiftshader` (virtual-time screenshots stall on the splash; real-time wait needed).

## Next queue (in order, one at a time)

1. Phase 2 remainder: **lava pit** (#8), **moving platforms** (#9), **double jump** (#10), **gem tiers** (#11) — see `ROADMAP.md`.
2. Then Phase 3: main menu, pause overlay, win screen.
3. Open question if asked: commit cadence — session 2 ended with two commits (`31daa9f` feature, docs follow).
