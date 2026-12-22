# Gem Rush 3D — Feature Roadmap

Project: `~/Documents/Projects/blender-godot-3d-game` (Godot 4.8, Compatibility renderer for Intel Mac)

## Status

- ✅ **Phase 1 — Polish & feel: DONE** (commit `9e6a21e`) — sound, pickup bursts, coyote-time jumping, spring-arm camera, timer + best time, git repo initialized.
- ✅ **Bug fix** (commit `d179f97`) — unreachable gem on the tall pink box at (13, -12) fixed with a step block (jump apex 1.45 m couldn't clear the 2.0 m top).
- ✅ **Phase 2 (partial) — Enemy DONE**: fire-breathing dragon (Blender `assets/dragon.glb` + `dragon.gd`) replaces the planned "Spiker"; hover-follow, telegraphed fireballs, hit = respawn + gem scatter + 3s invulnerability. Tuned once after playtest. Plus an **environment-dressing extra**: town ring (houses, tower, 6 wandering villagers) outside 1.6m walls. Remaining: lava pit, moving platforms, double jump, gem tiers.
- ⏳ **Phase 3 — Menus & meta: pending**
- ⏳ **Phase 4 — Content & accessibility: pending**
- 📄 **Session handoff**: see `PROGRESS.md` (file map, constants, verification commands, gotchas, next queue). Feature commit `31daa9f`.

## Current state

Third-person gem-collecting arena game:

- **World**: 40×40 arena with walls, jumpable platform obstacles, scattered trees/rocks (Blender-generated GLBs via `tools/make_assets.py`)
- **Player**: `CharacterBody3D` with a procedurally-animated Mario model (walk cycle, sprint lean, jump pose, idle sway — no AnimationPlayer)
- **Loop**: 12 spinning/bobbing gems, Area3D pickups, HUD counter + run timer + best time, win label, `R` restart, spring-arm mouse-look camera, procedural sound effects
- **Enemy**: fire-breathing dragon (`assets/dragon.glb` via `tools/make_dragon.py`, AI in `dragon.gd`) — hovers after the player, telegraphed fireballs; hit = respawn at spawn + scatter 1 gem + 3s invulnerability
- **Town surroundings**: ring of houses/tower + 6 wandering villagers (`tools/make_town.py`, `person.gd`) on a 0.7m dirt embankment outside 1.6m walls, visible over the wall tops; sky ambient light (0.3 energy) fills shadows
- **Remaining gaps**: no pause/menu, no hazards yet, no win screen (bare label), physical-key input only (no gamepad), single arena

## Constraints

- Stay on the **Compatibility renderer** (Intel Mac / MoltenVK): no SDFGI, no `PhysicalSkyMaterial`. Everything planned is renderer-safe (CPUParticles3D, audio, SpringArm3D all work there).
- Reuse the existing **headless Blender asset pipeline** (`tools/*.py`) for new props; keep joint-pivot + GLB export conventions.
- Verify every phase cheaply: headless `--quit-after` run, logic smoke tests (temp `SceneTree` script, deleted after), windowed screenshot script.

---

## Phase 1 — Polish & feel ✅ DONE

*Files touched: `player.gd`, `main.gd`, `main.tscn`, new `sfx/` assets*

1. **Sound** — small Python script in `tools/` to generate short WAVs (gem ding = two rising sine notes, jump whoosh, footstep tick, win fanfare) + `AudioStreamPlayer`s wired into pickup/jump/walk/win events.
2. **Gem pickup FX** — one-shot `CPUParticles3D` gold burst at the gem's position, HUD counter scale-tween pop.
3. **Jump feel** — coyote time (~0.12 s grace after leaving floor) + jump buffering (~0.15 s) in `player.gd`.
4. **Camera** — swap raw `Camera3D` offset for `SpringArm3D` (length ~7, exclusion mask on the Player) so it never clips through walls/obstacles.
5. **Timer & best time** — run timer on HUD; best time persisted via `ConfigFile` to `user://`; win label shows time + "New best!".
6. **Hygiene** — `git init` + a temporary headless smoke-test script (teleport onto gem → assert counter; fake velocity → assert limb swing), deleted after each run.

**Verify:** headless `--quit-after` run + windowed screenshot per phase.

## Phase 2 — Gameplay depth ⏳ pending

7. **Enemy** ✅ DONE — shipped as a fire-breathing **dragon** instead of the planned "Spiker" (Blender `assets/dragon.glb`, AI/spitting in `dragon.gd`, spawn + hit penalty in `main.gd`): hover-follow, wing-flap/tail-sway/jaw-telegraph animation, glowing fireballs with slight aim lead + random spread; touch or fireball hit = respawn at spawn + scatter 1 collected gem + 3s invulnerability. Balance constants at the top of `dragon.gd` (tuned once after the first playtest: SPEED 3.6, SPIT_INTERVAL 5.0, TELEGRAPH_TIME 0.9, FIREBALL_SPEED 10, AIM_SPREAD 0.7).
8. **Hazard** — one lava pit (emissive red `Area3D`); touch = respawn at spawn with a short screen flash.
9. **Moving platforms** — 1–2 `AnimatableBody3D` platforms ferrying you to the high gems (replaces/augments the static jumps).
10. **Extra move** — double jump (one extra air jump, resets on landing). Dash deferred — Shift is sprint; can revisit later.
11. **Gem tiers** — 2 rare big gems (bigger scale, unique emission color) worth double, so the 12 pickups aren't homogeneous.

## Phase 3 — Menus & meta ⏳ pending

12. **Main menu** — new `main_menu.tscn` (title + Play / Controls / Quit), becomes the main scene; Play loads `main.tscn`.
13. **Pause overlay** — repurpose `Esc` (currently only releases the mouse) into a real pause: overlay panel with Resume / Restart / Menu, `get_tree().paused` with `process_mode` handling on HUD.
14. **Win screen** — proper panel replacing the bare label: time, best time, gems, "Play again" + "Main menu" buttons, confetti particle burst.

## Phase 4 — Content & accessibility ⏳ pending

15. **InputMap migration** — move physical-key checks to actions (`move_forward`, `jump`, `sprint`…) in `project.godot` → gamepad works almost for free (Godot's default mapping + right-stick deadzone for look).
16. **Level system** — refactor world-building out of `main.gd` into per-level scripts/scenes; add 1–2 new arenas (e.g. a night-themed one with different sky colors/light energy); level-select buttons on the menu.
17. **New Blender props** — extend `tools/make_assets.py` with bridge, arch, fence, bush (the planned "Spiker" is superseded by the dragon; town/villager props live in `tools/make_town.py`); keep the pivot/export conventions already established.

---

## Suggested order & sizing

- Phase 1 ≈ one focused session, transforms game feel immediately
- Phase 2 ≈ one session (enemy + hazard are the meat; platforms/tiers are small)
- Phase 3 ≈ one session (mostly scene work)
- Phase 4 ≈ split across sessions; input migration first since it unblocks gamepad testing