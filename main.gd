extends Node3D

var gems_collected := 0
var gems_total := 0
var spinning: Array = []

# Gem tiers (#11): two rare gems (indices into gem_positions) sit on the tall
# structures, are bigger, glow violet and score double. Regular gems = 1 pt.
const GEM_RARE_INDICES := [0, 3]
const GEM_RARE_SCALE := 1.55
const GEM_RARE_VALUE := 2
const GEM_BURST_ALBEDO := Color(1.0, 0.75, 0.15)
const GEM_BURST_GLOW := Color(1.0, 0.6, 0.05)
const GEM_RARE_BURST_ALBEDO := Color(0.82, 0.5, 1.0)
const GEM_RARE_BURST_GLOW := Color(0.55, 0.12, 1.0)
var score := 0
var collected_values: Array = []   # values of collected gems, newest last (for scatter)

# Run timer + persistent best time (saved to user://gem_rush.cfg).
var elapsed := 0.0
var finished := false
var best_time := -1.0

var gem_player: AudioStreamPlayer
var win_player: AudioStreamPlayer

# Dragon hit penalty: brief invulnerability after a hit so it can't chain.
const PLAYER_SPAWN := Vector3(0, 1, 14)
var dragon_invuln := 0.0

# Lava pit hazard (#8): a glowing pool in the arena. Touching it respawns
# the player at PLAYER_SPAWN with a short orange screen flash.
const LAVA_CENTER := Vector3(5.0, 0.0, -2.0)
const LAVA_SIZE := Vector3(10.0, 0.0, 5.0)   # x/z footprint (y unused)
const LAVA_FLASH := Color(1.0, 0.35, 0.05, 0.65)
const LAVA_FLASH_TIME := 0.5
const LAVA_GLOW := 0.8          # base emission energy (pulses +/- 0.2); higher clips to white
const LAVA_GLOW_PULSE := 0.2
var lava_invuln := 0.0
var lava_mat: StandardMaterial3D
var flash_rect: ColorRect

func _mat(color: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

func _box(pos: Vector3, size: Vector3, color: Color, parent: Node = self) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new(); box.size = size; box.material = _mat(color)
	mesh_inst.mesh = box
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new(); shape.size = size
	col.shape = shape
	body.add_child(mesh_inst); body.add_child(col)
	parent.add_child(body)
	return body

func _load_glb(path: String) -> Node3D:
	var scene: PackedScene = load(path)
	return scene.instantiate() as Node3D

func _ready() -> void:
	# Ground (grass-green slab + dirt edge visual via second thin box)
	_box(Vector3(0, -0.5, 0), Vector3(40, 1, 40), Color(0.25, 0.65, 0.25))

	# Perimeter walls so the player can't leave the arena. 1.6m tall: the
	# jump apex (~1.4m) stays below the top, but the 1.6m eye line clears
	# it, so the town outside (villagers, houses) is visible over the wall.
	var wall_col := Color(0.55, 0.35, 0.18)
	_box(Vector3(0, 0.8, -20), Vector3(40, 1.6, 1), wall_col)
	_box(Vector3(0, 0.8, 20), Vector3(40, 1.6, 1), wall_col)
	_box(Vector3(-20, 0.8, 0), Vector3(1, 1.6, 40), wall_col)
	_box(Vector3(20, 0.8, 0), Vector3(1, 1.6, 40), wall_col)

	# Surroundings outside the walls: large outer ground, a raised dirt
	# embankment ring the villagers walk on (its 0.7m top stays below the
	# 1.6m wall-top sight line, so villagers read waist-up over the wall),
	# and a ring of Blender houses/towers behind it.
	_box(Vector3(0, -0.56, 0), Vector3(300, 1, 300), Color(0.16, 0.38, 0.18))
	var path_col := Color(0.62, 0.48, 0.30)
	_box(Vector3(0, 0.3, -26.5), Vector3(58, 0.8, 5.0), path_col)
	_box(Vector3(0, 0.3, 26.5), Vector3(58, 0.8, 5.0), path_col)
	_box(Vector3(-26.5, 0.3, 0), Vector3(5.0, 0.8, 58), path_col)
	_box(Vector3(26.5, 0.3, 0), Vector3(5.0, 0.8, 58), path_col)

	var building_scenes: Array = [
		load("res://assets/house_a.glb"),
		load("res://assets/house_b.glb"),
		load("res://assets/tower.glb"),
	]
	for side in 4:
		for t in [-27.0, -16.0, -5.0, 6.0, 17.0, 28.0]:
			if randf() < 0.22:
				continue
			var dist := randf_range(34.0, 40.0)
			var pos := Vector3.ZERO
			match side:
				0: pos = Vector3(t, 0, -dist)
				1: pos = Vector3(t, 0, dist)
				2: pos = Vector3(-dist, 0, t)
				3: pos = Vector3(dist, 0, t)
			var pick: int = [0, 0, 1, 1, 2][randi() % 5]
			var b: Node3D = (building_scenes[pick] as PackedScene).instantiate()
			b.position = pos
			b.scale = Vector3.ONE * randf_range(1.05, 1.5) * (0.85 if pick == 2 else 1.0)
			add_child(b)
			b.look_at(Vector3(0, pos.y, 0), Vector3.UP)

	var person_paths := [
		"res://assets/person_a.glb",
		"res://assets/person_b.glb",
		"res://assets/person_c.glb",
	]
	for i in 6:
		var v := Node3D.new()
		v.set_script(preload("res://person.gd"))
		v.set("model_path", person_paths[i % 3])
		var ring_t := randf_range(-26.0, 26.0)
		match i % 4:
			0: v.position = Vector3(ring_t, 0.7, -26.5)
			1: v.position = Vector3(ring_t, 0.7, 26.5)
			2: v.position = Vector3(-26.5, 0.7, ring_t)
			_: v.position = Vector3(26.5, 0.7, ring_t)
		add_child(v)

	# Obstacles / platforms (jump on the low ones to reach gems)
	_box(Vector3(-8, 0.5, -6), Vector3(4, 1, 4), Color(0.7, 0.5, 0.25))
	_box(Vector3(-8, 1.6, -6), Vector3(2.5, 1.2, 2.5), Color(0.8, 0.6, 0.3))
	_box(Vector3(9, 0.5, 5), Vector3(5, 1, 3), Color(0.45, 0.45, 0.7))
	_box(Vector3(0, 0.5, 10), Vector3(3, 1, 3), Color(0.7, 0.5, 0.25))
	_box(Vector3(13, 1.0, -12), Vector3(3, 2, 3), Color(0.6, 0.3, 0.3))
	# Step onto the tall pink box: jump apex (1.45m) from its 1.0m top clears the 2.0m top.
	_box(Vector3(13, 0.5, -9.4), Vector3(2.5, 1.0, 1.6), Color(0.6, 0.3, 0.3))

	# Lava pit hazard (emissive pool, sparking embers, orange glow).
	_make_lava()

	# Moving platforms (#9): a ferry across the lava pit, and a lift up to
	# the high platform on the west side (an alternative to the double jump).
	var ferry := _make_platform(
		Vector3(1.6, 0.3, -2.0), Vector3(8.4, 0.3, -2.0),
		Vector3(2.8, 0.35, 2.2), Color(0.36, 0.42, 0.52), 7.0, 0.6, 0.0)
	ferry.name = "LavaFerry"
	var lift := _make_platform(
		Vector3(-4.6, 0.15, -6.0), Vector3(-4.6, 2.45, -6.0),
		Vector3(2.2, 0.3, 2.2), Color(0.36, 0.42, 0.52), 8.0, 0.8, 0.0)
	lift.name = "WestLift"

	# Blender props: trees & rocks
	var tree_scene: PackedScene = load("res://assets/tree.glb")
	var rock_scene: PackedScene = load("res://assets/rock.glb")
	for pos in [Vector3(-15,0,-15), Vector3(16,0,-6), Vector3(-16,0,8), Vector3(6,0,-17), Vector3(-4,0,16)]:
		var t: Node3D = tree_scene.instantiate(); t.position = pos
		t.scale = Vector3.ONE * randf_range(0.9, 1.3); t.rotation.y = randf() * TAU
		add_child(t)
	for pos in [Vector3(-12,0,2), Vector3(4,0,-9), Vector3(15,0,13), Vector3(-2,0,-14)]:
		var r: Node3D = rock_scene.instantiate(); r.position = pos
		r.scale = Vector3.ONE * randf_range(0.8, 1.5); r.rotation.y = randf() * TAU
		add_child(r)

	# Gems: one floating on the high platform, rest around the arena
	var gem_positions := [
		Vector3(-8, 3.2, -6), Vector3(9, 2.0, 5), Vector3(0, 1.8, 10),
		Vector3(13, 3.2, -12), Vector3(-15, 1.4, -15), Vector3(16, 1.4, -6),
		Vector3(-16, 1.4, 8), Vector3(6, 1.4, -17), Vector3(-4, 1.4, 16),
		Vector3(-12, 1.4, 2), Vector3(4, 1.4, -9), Vector3(15, 1.4, 13),
	]
	gems_total = gem_positions.size()
	for i in gem_positions.size():
		_spawn_gem(gem_positions[i], i, i in GEM_RARE_INDICES)
	_update_hud()

	# Sound players (streams generated by tools/make_sfx.py).
	gem_player = AudioStreamPlayer.new()
	gem_player.stream = load("res://sfx/gem.wav") as AudioStream
	add_child(gem_player)
	win_player = AudioStreamPlayer.new()
	win_player.stream = load("res://sfx/win.wav") as AudioStream
	add_child(win_player)

	best_time = _load_best()
	_update_best_label()
	$HUD/TimerLabel.text = "Time: 0.0s"

	# Full-screen flash overlay for hazard hits (topmost HUD child).
	flash_rect = ColorRect.new()
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color(1, 1, 1, 0)
	$HUD.add_child(flash_rect)

	# Fire-spitting dragon (Blender model in assets/dragon.glb, logic in
	# dragon.gd): hovers after the player and spits fireballs at them.
	var dragon := CharacterBody3D.new()
	dragon.set_script(preload("res://dragon.gd"))
	dragon.set("target", $Player)
	dragon.position = Vector3(-11, 3, -11)
	add_child(dragon)
	dragon.connect("hit_player", Callable(self, "_on_dragon_hit_player"))

	# Global illumination here is sky image-based lighting (see the
	# Environment in main.tscn). True SDFGI/VoxelGI compute shaders cannot
	# compile on Intel Macs via MoltenVK (verified: 86 Vulkan errors), so
	# this project uses the Compatibility renderer, where the sky works.

func _spawn_gem(pos: Vector3, index: int, rare := false) -> void:
	var value: int = GEM_RARE_VALUE if rare else 1
	var area := Area3D.new()
	area.name = "Gem%d" % index
	area.position = pos
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new(); sphere.radius = 1.25 if rare else 1.1
	col.shape = sphere
	area.add_child(col)
	var visual: Node3D = _load_glb("res://assets/gem.glb")
	if rare:
		visual.scale = Vector3.ONE * GEM_RARE_SCALE
		_recolor_meshes(visual, _rare_gem_material())
	area.add_child(visual)
	area.body_entered.connect(_on_gem_body_entered.bind(area, value, rare))
	add_child(area)
	spinning.append({"node": area, "base_y": pos.y, "phase": float(index) * 0.7, "value": value, "rare": rare})

## Violet emissive crystal material for the rare gems (overrides the gold GLB material).
func _rare_gem_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.2, 0.95)
	m.metallic = 0.7
	m.roughness = 0.2
	m.emission_enabled = true
	m.emission = Color(0.6, 0.12, 1.0)
	m.emission_energy_multiplier = 1.0
	return m

func _recolor_meshes(root: Node, mat: Material) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, mat)

## Lava pit (#8): a flat glowing pool sitting on the arena floor. The Area3D
## spans the whole pool so walking/jumping into it triggers the respawn.
func _make_lava() -> void:
	var pit := Node3D.new()
	pit.name = "LavaPit"
	pit.position = LAVA_CENTER
	add_child(pit)

	# Dark basalt crust framing the molten surface.
	var crust := MeshInstance3D.new()
	var crust_mesh := BoxMesh.new()
	crust_mesh.size = Vector3(LAVA_SIZE.x + 1.0, 0.05, LAVA_SIZE.z + 1.0)
	crust_mesh.material = _mat(Color(0.10, 0.06, 0.05), 0.95)
	crust.mesh = crust_mesh
	crust.position = Vector3(0, 0.025, 0)
	pit.add_child(crust)

	# Emissive lava surface (its glow pulses in _process).
	lava_mat = StandardMaterial3D.new()
	lava_mat.albedo_color = Color(0.35, 0.05, 0.0)
	lava_mat.roughness = 0.6
	lava_mat.emission_enabled = true
	lava_mat.emission = Color(1.0, 0.3, 0.01)
	lava_mat.emission_energy_multiplier = LAVA_GLOW
	var surface := MeshInstance3D.new()
	# Own render layer (2) so the pit's omni light skips the surface and
	# doesn't wash the molten colour out.
	surface.layers = 2
	var surf_mesh := BoxMesh.new()
	surf_mesh.size = Vector3(LAVA_SIZE.x, 0.08, LAVA_SIZE.z)
	surf_mesh.material = lava_mat
	surface.mesh = surf_mesh
	surface.position = Vector3(0, 0.05, 0)
	pit.add_child(surface)

	# Orange light so the pit glows on the floor around it.
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.4, 0.08)
	light.light_energy = 1.8
	light.omni_range = 9.0
	light.light_cull_mask = 0xFFFFF & ~0x2
	light.position = Vector3(0, 1.0, 0)
	pit.add_child(light)

	# Rising embers.
	var embers := CPUParticles3D.new()
	embers.amount = 36
	embers.lifetime = 2.2
	embers.preprocess = 2.0
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(LAVA_SIZE.x * 0.5 - 0.2, 0.05, LAVA_SIZE.z * 0.5 - 0.2)
	embers.position = Vector3(0, 0.1, 0)
	embers.direction = Vector3(0, 1, 0)
	embers.spread = 12.0
	embers.initial_velocity_min = 0.5
	embers.initial_velocity_max = 1.6
	embers.gravity = Vector3(0, 0.3, 0)
	embers.scale_amount_min = 0.6
	embers.scale_amount_max = 1.2
	var ember_quad := BoxMesh.new(); ember_quad.size = Vector3.ONE * 0.07
	var ember_mat := StandardMaterial3D.new()
	ember_mat.albedo_color = Color(1.0, 0.45, 0.06)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(1.0, 0.3, 0.02)
	ember_mat.emission_energy_multiplier = 1.2
	ember_quad.material = ember_mat
	embers.mesh = ember_quad
	pit.add_child(embers)

	# Hazard trigger covering the whole pool. Kept low (0.05..0.45m) so a
	# player riding the platform above the lava doesn't touch it.
	var area := Area3D.new()
	area.name = "Hazard"
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(LAVA_SIZE.x, 0.4, LAVA_SIZE.z)
	col.shape = shape
	col.position = Vector3(0, 0.25, 0)
	area.add_child(col)
	area.body_entered.connect(_on_lava_body_entered)
	pit.add_child(area)

## Moving platform (#9): AnimatableBody3D that ping-pongs between a and b.
## A thin glowing strip on top marks the ride surface.
func _make_platform(a: Vector3, b: Vector3, size: Vector3, color: Color,
		period: float, pause: float, phase: float) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.set_script(load("res://moving_platform.gd"))
	body.set("point_a", a)
	body.set("point_b", b)
	body.set("period", period)
	body.set("pause", pause)
	body.set("phase", phase)
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new(); box.size = size; box.material = _mat(color, 0.55)
	mesh_inst.mesh = box
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new(); shape.size = size
	col.shape = shape
	# Visual-only glow strip on the top face.
	var strip := MeshInstance3D.new()
	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3(size.x * 0.55, 0.03, 0.2)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.95, 0.8, 0.3)
	sm.emission_enabled = true
	sm.emission = Color(1.0, 0.75, 0.2)
	sm.emission_energy_multiplier = 0.9
	strip_mesh.material = sm
	strip.mesh = strip_mesh
	strip.position = Vector3(0, size.y * 0.5 + 0.015, 0)
	body.add_child(mesh_inst)
	body.add_child(col)
	body.add_child(strip)
	add_child(body)
	return body

## Lava touch: back to spawn with a short orange screen flash.
func _on_lava_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player") or finished or lava_invuln > 0.0:
		return
	lava_invuln = 1.0
	var p: CharacterBody3D = $Player
	p.global_position = PLAYER_SPAWN
	p.velocity = Vector3.ZERO
	_flash_screen(LAVA_FLASH, LAVA_FLASH_TIME)

func _flash_screen(c: Color, dur: float) -> void:
	if flash_rect == null:
		return
	flash_rect.color = c
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)

func _process(delta: float) -> void:
	dragon_invuln = maxf(dragon_invuln - delta, 0.0)
	lava_invuln = maxf(lava_invuln - delta, 0.0)
	if not finished:
		elapsed += delta
		$HUD/TimerLabel.text = "Time: %.1fs" % elapsed
	var t := Time.get_ticks_msec() / 1000.0
	if lava_mat:
		lava_mat.emission_energy_multiplier = LAVA_GLOW + sin(t * 3.0) * LAVA_GLOW_PULSE
	for item in spinning:
		var n: Node3D = item.node
		n.rotation.y += delta * 2.5
		n.position.y = item.base_y + sin(t * 2.0 + item.phase) * 0.18

func _on_gem_body_entered(body: Node3D, area: Area3D, value: int, rare: bool) -> void:
	if not body.is_in_group("player"):
		return
	if rare:
		_spawn_burst(area.global_position, GEM_RARE_BURST_ALBEDO, GEM_RARE_BURST_GLOW, 46)
	else:
		_spawn_burst(area.global_position, GEM_BURST_ALBEDO, GEM_BURST_GLOW)
	gems_collected += 1
	score += value
	collected_values.append(value)
	spinning = spinning.filter(func(item): return item.node != area)
	area.queue_free()
	_update_hud()
	_pop_count_label()
	if gem_player:
		# Rare gems ring deeper than the regular gold ones.
		gem_player.pitch_scale = randf_range(0.7, 0.85) if rare else randf_range(0.95, 1.2)
		gem_player.play()
	if gems_collected >= gems_total:
		_win()

## Free-air gem drop for the dragon scatter penalty; never inside the lava pit.
func _random_gem_pos() -> Vector3:
	for attempt in 20:
		var p := Vector3(randf_range(-16.0, 16.0), 1.6, randf_range(-16.0, 16.0))
		if absf(p.x - LAVA_CENTER.x) > LAVA_SIZE.x * 0.5 + 1.2 \
				or absf(p.z - LAVA_CENTER.z) > LAVA_SIZE.z * 0.5 + 1.2:
			return p
	return Vector3(-16.0, 1.6, 16.0)

## Dragon touch / fireball hit: send the player back to spawn and scatter
## one collected gem back into the arena as a fresh pickup.
func _on_dragon_hit_player() -> void:
	if finished or dragon_invuln > 0.0:
		return
	dragon_invuln = 3.0
	var p: CharacterBody3D = $Player
	p.global_position = PLAYER_SPAWN
	p.velocity = Vector3.ZERO
	if gems_collected > 0:
		# Scatter the most recently collected gem back as a regular (1 pt) pickup.
		# The dropped gem replaces the lost one, so gems_total stays unchanged
		# (incrementing it too made the win count unreachable after any hit).
		var lost: int = collected_values.pop_back() if not collected_values.is_empty() else 1
		score -= lost
		gems_collected -= 1
		_spawn_gem(_random_gem_pos(), gems_total)
		_update_hud()

func _win() -> void:
	finished = true
	var is_new_best := best_time < 0.0 or elapsed < best_time
	if is_new_best:
		best_time = elapsed
		_save_best(best_time)
		_update_best_label()
	$HUD/WinLabel.text = "You win!\nTime: %.1fs   Best: %.1fs%s\nScore: %d\nPress R to play again" % [
		elapsed, best_time, "  (New best!)" if is_new_best else "", score]
	$HUD/WinLabel.visible = true
	if win_player:
		win_player.play()

## Particle burst at a collected gem (auto-freed after the burst).
func _spawn_burst(pos: Vector3, albedo := GEM_BURST_ALBEDO, glow := GEM_BURST_GLOW, amount := 28) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 0.7
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -4, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	var quad := BoxMesh.new()
	quad.size = Vector3.ONE * 0.09
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = glow
	m.emission_energy_multiplier = 2.0
	quad.material = m
	p.mesh = quad
	p.position = pos
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free())

func _pop_count_label() -> void:
	var label: Label = $HUD/CountLabel
	if label.pivot_offset == Vector2.ZERO:
		label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE * 1.35
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _update_best_label() -> void:
	$HUD/BestLabel.text = "Best: %.1fs" % best_time if best_time >= 0.0 else "Best: --"

func _load_best() -> float:
	var cfg := ConfigFile.new()
	if cfg.load("user://gem_rush.cfg") == OK:
		return float(cfg.get_value("records", "best_time", -1.0))
	return -1.0

func _save_best(t: float) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("records", "best_time", t)
	cfg.save("user://gem_rush.cfg")

func _update_hud() -> void:
	$HUD/CountLabel.text = "Gems: %d / %d" % [gems_collected, gems_total]
	$HUD/ScoreLabel.text = "Score: %d" % score
