# Gem Rush 3D — Session Handoff

Last updated: session 3 (finished Phase 2: lava pit, moving platforms, double jump, gem tiers).
Feature commits: `f41c753` (lava), `a4e0bf8` (platforms), `ce479e7` (double jump), `e3b7923` (gem tiers + scatter fix).
GitHub: **https://github.com/imrankhankgm/mario-villager-game** (public, branch `main`, remote `origin` wired up; `credential.helper=osxkeychain` set in this repo so pushes just work).
Read this + `ROADMAP.md` before continuing. Work style the user expects: **one roadmap point at a time**, visual/behavioral verification before moving on, commit + push after each verified feature, casual balance tweaks via constants.

## What session 3 shipped (Phase 2 complete)

1. **Lava pit** (`main.gd`: `_make_lava`, `_on_lava_body_entered`, `_flash_screen`)
   - `LAVA_CENTER (5, 0, −2)`, `LAVA_SIZE 10 × 5` (x/z). Flat emissive pool: pulsing surface (render layer 2), dark basalt crust, 36 rising ember particles, OmniLight glow (cull mask excludes layer 2). No physical collision — the hazard is an `Area3D`.
   - Trigger is a **thin** box (local y 0.05–0.45) so a player riding the platform 0.48 m above the lava does NOT touch it. Don't make it a full-height box again.
   - Touch = respawn at `PLAYER_SPAWN` + 0.5 s orange full-screen flash (`flash_rect`, topmost HUD child, tween on `color:a`). `lava_invuln = 1.0` debounce. No gem penalty for lava (unlike the dragon).
   - Emission constants: `LAVA_GLOW 0.8`, `LAVA_GLOW_PULSE 0.2`. Higher values clip pure white under ACES tonemap (tonemap 3).
2. **Moving platforms** (`moving_platform.gd` + `main.gd`: `_make_platform`)
   - `AnimatableBody3D`, `sync_to_physics = true`, smoothstep ping-pong in `_physics_process` between `point_a` / `point_b`; exported vars `period`, `pause`, `phase`. Godot's CharacterBody3D platform-velocity handling carries the player — verified on both platforms.
   - `LavaFerry`: 2.8×0.35×2.2, x 1.6 → 8.4 at z = −2 (across the pit), period 7.0, pause 0.6.
   - `WestLift`: 2.2×0.3×2.2, y 0.15 → 2.45 at (−4.6, −6) (beside the west stack), period 8.0, pause 0.8. Top aligns with the stack's 2.2 m top block.
   - Both slate-blue with a thin yellow emissive top strip (visual-only child). Moving = slate blue so they don't blend into tan obstacles.
3. **Double jump** (`player.gd`: `AIR_JUMPS 1`, `AIR_JUMP_VELOCITY 7.6`, `air_jumps_left`)
   - One extra mid-air jump, refilled on landing; higher-pitched jump sound + white puff particles (`_spawn_double_jump_puff`, parented to the world like fireballs). HelpLabel text updated.
   - Measured: single apex ≈1.42 m above ground, double ≈2.74 m; a third press does nothing.
   - **Containment note:** double-jump apex (2.74 m) clears the 1.6 m wall top, so the arena is contained by the `clampf(global_position.x/z, −19, 19)` in `player.gd` (wall inner faces are at ±19.5), not by wall height anymore. The player can stand on the 2.2 m west-stack top directly with a double jump.
4. **Gem tiers** (`main.gd`: `GEM_RARE_INDICES`, `_spawn_gem(pos, index, rare)`, `_rare_gem_material`, `_recolor_meshes`)
   - Indices 0 and 3 of `gem_positions` (the high gems on the west stack and the pink box) are rare: 1.55× scale, violet emissive override material on the gold GLB surfaces, value 2, pickup sphere 1.25 (normal 1.1), 46-particle violet burst, lower pickup pitch (0.7–0.85).
   - Regular gems value 1. `score` accumulated on pickup, shown in new `HUD/ScoreLabel` (top-right, under BestLabel) and on the win label.
   - Dragon scatter: pops the newest collected gem's value (`collected_values`), subtracts from score, respawns a regular 1-pt gem at `_random_gem_pos()` (rejection-sampled outside the lava pit + 1.2 m margin).
   - **Pre-existing bug fixed:** scatter used to do `gems_total += 1` as well as `gems_collected -= 1`, so after any dragon hit the HUD total exceeded what was collectable and the win was unreachable. Total now stays 12; the dropped gem replaces the lost one.
5. **Docs** — README, ROADMAP, PROGRESS updated.

## Session 2 (still-valid reference)

- **Dragon** (`tools/make_dragon.py` → `assets/dragon.glb`, `dragon.gd`): hover-follow, telegraphed fireballs (`TELEGRAPH_TIME 0.9`, jaw open + mouth flame), hit = respawn + scatter + `dragon_invuln = 3.0`. Balance at top of `dragon.gd`: `SPEED 3.6`, `STOP_DIST 4.6`, `ATTACK_RANGE 10`, `SPIT_INTERVAL 5.0`, `FIREBALL_SPEED 10`, `AIM_LEAD 0.12`, `AIM_SPREAD 0.7`.
- **Town** (`tools/make_town.py` → `house_a/b.glb`, `tower.glb`, `person_a/b/c.glb`; `person.gd`): outer 300×300 ground, 0.7 m embankment ring at ±26.5, buildings at 34–40 facing centre, 6 villagers walking the ring perimeter parametrically (never straight lines between targets).
- **Lighting** (`main.tscn` Environment): `ambient_light_source = 2` (sky) + `ambient_light_energy = 0.3`; sun `light_energy = 1.3`; tonemap 3 (ACES). 0 = pitch-black shadows; 0.9 = flat/cartoonish (user rejected).

## Key numbers

| Thing | Value |
|---|---|
| Player | walk 7.0 / sprint 11.0, jump 8.0 / gravity 22.0, coyote 0.12, buffer 0.15, eye 1.6 m |
| Double jump | `AIR_JUMPS 1`, `AIR_JUMP_VELOCITY 7.6`; apex ≈ 1.42 m single, ≈ 2.74 m double |
| Arena | 40×40, walls ±20 (inner faces ±19.5) at 1.6 m tall; player clamped to x/z ±19 |
| Spatial clamp | player `±19.0`, dragon `±18.5` |
| Lava pit | centre (5, 0, −2), 10×5 footprint, trigger y 0.05–0.45, glow 0.8 ± 0.2, flash α 0.65 over 0.5 s |
| LavaFerry | 2.8×0.35×2.2, x 1.6↔8.4, z = −2, period 7.0, pause 0.6 |
| WestLift | 2.2×0.3×2.2, x = −4.6, z = −6, y 0.15↔2.45, period 8.0, pause 0.8 |
| Gems | 12 total: 10 × 1 pt + 2 rare × 2 pt (indices 0, 3); rare scale 1.55; pickup radii 1.1 / 1.25 |
| Dragon | spawn (−11, 3, −11); hit → spawn (0, 1, 14), 3 s invuln, scatter newest gem as 1-pt pickup |
| Town ring | embankment top y = 0.7, centreline ±26.5, buildings 34–40 |
| Lighting | sun 1.3, ambient sky source energy 0.3, tonemap 3 |

## Verify cheaply (established recipe)

```sh
# after changing a tools/*.py generator:
"/Applications/Blender.app/Contents/MacOS/Blender" --background --python tools/make_town.py
# after changing GLBs or .tscn:
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path . --import
# error check (expect 0 ERROR lines; grep -c exits 1 when the count is 0):
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path . --quit-after 300 2>&1 | grep -cE "ERROR"
# behaviour smoke test (temp res://test_tmp.gd extends SceneTree, DELETE after):
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path . --script res://test_tmp.gd
# windowed screenshot (temp res://shot_tmp.gd extends SceneTree, DELETE script + png after):
"/Applications/Godot.app/Contents/MacOS/Godot" --path . --script res://shot_tmp.gd
```

Behaviour-test pattern that works: instantiate `main.tscn` yourself (`root.add_child(main)`), `await process_frame` + a few `await physics_frame`, then drive real systems — teleport the player into a hazard/gem (`body_entered` fires), or fake key presses with `Input.parse_input_event(InputEventKey)` (set both `keycode` and `physical_keycode`, press, wait 3 physics frames, release) to exercise jump logic. Free any node in group `dragon` first so it doesn't hit the test player. Read values from `main.gd`'s vars/HUD labels and print `PASS`/`FAIL`.

Screenshot lessons: aim the debug camera at a **real actor**; stand the camera at player eye height or above and look at the feature; wait ~40+ frames so particles/emissive settle. The player model stands at spawn and appears in some shots — move it aside for clean views. Remove the dragon or accept it in frame.

## Gotchas that cost time

- `get_tree().current_scene` is **null** under a `--script` SceneTree harness → parent spawned projectiles/particles to `get_parent()` with `get_tree().root` fallback.
- Facing convention: town/dragon/villager models face Blender **+Y** → Godot **−Z**, so `look_at` works with no rotation. (`mario.glb` carries a 180° Y rotation in its scene transform.)
- Unseeded `randf()` in `main.gd` town placement → building layout varies per run. Fine, but don't be surprised by screenshot differences.
- macOS has no GNU `timeout`; use Godot's `--quit-after N`.
- **ACES tonemap clips bright emissives to white.** If an emissive surface renders white instead of its colour, lower `emission_energy_multiplier` (lava needed ≈0.8, not 2.4). `MeshInstance3D` has no `light_mask` — use render `layers` + `Light3D.light_cull_mask` to exempt a surface from a light.
- **`await physics_frame` resumes at the start of the next physics tick**, before that tick's `_physics_process` — reading `is_on_floor()` / `air_jumps_left` right after the await gives the previous tick's end state (e.g. `air_jumps_left` still 0 on the landing frame). Wait 2–3 extra frames before asserting post-landing state.
- **Smoke tests that collect all gems call `_win()` and overwrite the user's real best time in `user://gem_rush.cfg`** (`~/Library/Application Support/Godot/app_userdata/Gem Rush 3D/gem_rush.cfg`). Snapshot it before such a test and restore it after (session 3 test set it to 1.0 s once and restored 44.5 s).
- `gems_total` must NEVER be incremented on scatter — the scattered gem replaces the lost one (incrementing it made the win unreachable).
- `AnimatableBody3D` platforms must be moved in `_physics_process` with `sync_to_physics` on to carry a `CharacterBody3D`; setting `global_position` on them works too since main's origin is zero.

## Web export (setup session)

- `export_presets.cfg`: one "Web" preset, **thread support OFF** (`variant/thread_support=false` → `web_nothreads_release.zip`; runs on any static host, no COOP/COEP needed), export path `build/web/index.html`. `build/` gitignored.
- Templates live in `~/Library/Application Support/Godot/export_templates/4.8.stable/` (web zips extracted from the 4.8-stable `.tpz`; the editor's *Manage Export Templates* installs the same files).
- Build: `mkdir -p build/web && Godot --headless --path . --export-release "Web" build/web/index.html` — **the CLI export fails if the output folder doesn't exist** (the editor UI creates it via the folder picker, CLI doesn't).
- Serve: `python3 tools/serve_web.py` (vendored Godot `platform/web/serve.py`, default root `build/web`, port 8060, opens browser; `-n` to skip).
- Verified 2026-12-23: headless Chrome + SwiftShader, real-time CDP screenshot shows the arena running. Console: engine v4.8, WebGL2 Compatibility renderer, "single-threaded, no GDExtension"; only exception is the expected pointer-lock refusal without a user gesture.
- Gotcha: the OpenCode **in-app browser has no WebGL2** — it always shows "WebGL2 missing" for Godot web builds. Don't use it to verify; use headless Chrome with `--use-angle=swiftshader --enable-unsafe-swiftshader` (virtual-time screenshots stall on the splash; real-time wait needed).
- After Phase 2 the web build in `build/web` is stale (pre-lava/platforms/double-jump/gem-tiers) until re-exported.

## Next queue (in order, one at a time)

1. **Phase 3 — Menus & meta**: win screen panel (#14), pause overlay (#13), main menu (#12, becomes the main scene) — see `ROADMAP.md`. No new assets needed; mostly scene/UI work. Remember HUD `process_mode` when `get_tree().paused` is used.
2. Then Phase 4: InputMap migration (#15), level system (#16), new Blender props (#17).
