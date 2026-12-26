# AGENTS.md — mario-villager-game (Gem Rush 3D)

Godot 4.8 third-person gem-collecting game. **Compatibility renderer** (Intel Mac / MoltenVK): no SDFGI, no PhysicalSkyMaterial. All 3D assets are headless-Blender-generated GLBs.

## Before planning work

Read `PROGRESS.md` (session handoff: constants, verification recipe, gotchas, next queue) and `ROADMAP.md` (phase plan).

## Workflow rules (user expects this)

- Implement **one roadmap feature at a time**; verify visually/behaviorally before moving on.
- After each verified feature: commit, then `git push origin main` (GitHub `imrankhankgm/mario-villager-game`, credentials already in keychain).
- Balance/feel changes go in named constants at the top of the script.

## Pipeline & verification commands

```sh
# Regenerate GLBs after editing a tools/*.py generator:
"/Applications/Blender.app/Contents/MacOS/Blender" --background --python tools/make_town.py
# After changing GLBs or .tscn:
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path . --import
# Error check — expect 0 ERROR lines:
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path . --quit-after 300 2>&1 | grep -cE "ERROR"
# Visual check: temp res://shot_tmp.gd (extends SceneTree) windowed screenshot, camera at
# player eye height 1.6m aimed at a REAL actor; DELETE the script + png afterwards.
```

## Hard-won conventions (don't regress)

- GLB models face Blender **+Y → Godot −Z**, so `look_at()` needs no rotation. Exception: `mario.glb` carries 180° Y in its scene transform. Verify facing with a dot-product smoke test.
- In a `--script` SceneTree harness, `get_tree().current_scene` is **null** — parent spawned objects to `get_parent()` with `get_tree().root` fallback.
- Walls stay at **1.6m** (player eye line). Since the double jump (apex ~2.7m), containment is the `clampf(global_position.x/z, −19, 19)` in `player.gd` (wall inner faces ±19.5) — don't remove it. Villagers walk the **0.7m embankment ring perimeter** parametrically (`person.gd`) — never straight lines between ring targets (they'd float over grass).
- Lighting: `ambient_light_source = 2` (sky), energy **0.3** vs sun **1.3**. 0 = pitch-black shadows; 0.9 = flat/cartoonish (user rejected).
- Wings/membranes are flat thin-cube panels with yaw-only rotation — rotated cones read as crossed planks.
