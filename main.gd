extends Node3D

var gems_collected := 0
var gems_total := 0
var spinning: Array = []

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

	# Perimeter walls so the player can't leave the arena
	var wall_col := Color(0.55, 0.35, 0.18)
	_box(Vector3(0, 1, -20), Vector3(40, 2, 1), wall_col)
	_box(Vector3(0, 1, 20), Vector3(40, 2, 1), wall_col)
	_box(Vector3(-20, 1, 0), Vector3(1, 2, 40), wall_col)
	_box(Vector3(20, 1, 0), Vector3(1, 2, 40), wall_col)

	# Obstacles / platforms (jump on the low ones to reach gems)
	_box(Vector3(-8, 0.5, -6), Vector3(4, 1, 4), Color(0.7, 0.5, 0.25))
	_box(Vector3(-8, 1.6, -6), Vector3(2.5, 1.2, 2.5), Color(0.8, 0.6, 0.3))
	_box(Vector3(9, 0.5, 5), Vector3(5, 1, 3), Color(0.45, 0.45, 0.7))
	_box(Vector3(0, 0.5, 10), Vector3(3, 1, 3), Color(0.7, 0.5, 0.25))
	_box(Vector3(13, 1.0, -12), Vector3(3, 2, 3), Color(0.6, 0.3, 0.3))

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
		_spawn_gem(gem_positions[i], i)
	_update_hud()

	# Global illumination here is sky image-based lighting (see the
	# Environment in main.tscn). True SDFGI/VoxelGI compute shaders cannot
	# compile on Intel Macs via MoltenVK (verified: 86 Vulkan errors), so
	# this project uses the Compatibility renderer, where the sky works.

func _spawn_gem(pos: Vector3, index: int) -> void:
	var area := Area3D.new()
	area.name = "Gem%d" % index
	area.position = pos
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new(); sphere.radius = 1.1
	col.shape = sphere
	area.add_child(col)
	var visual: Node = _load_glb("res://assets/gem.glb")
	area.add_child(visual)
	area.body_entered.connect(_on_gem_body_entered.bind(area))
	add_child(area)
	spinning.append({"node": area, "base_y": pos.y, "phase": float(index) * 0.7})

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for item in spinning:
		var n: Node3D = item.node
		n.rotation.y += delta * 2.5
		n.position.y = item.base_y + sin(t * 2.0 + item.phase) * 0.18

func _on_gem_body_entered(body: Node3D, area: Area3D) -> void:
	if not body.is_in_group("player"):
		return
	gems_collected += 1
	spinning = spinning.filter(func(item): return item.node != area)
	area.queue_free()
	_update_hud()
	if gems_collected >= gems_total:
		$HUD/WinLabel.visible = true

func _update_hud() -> void:
	$HUD/CountLabel.text = "Gems: %d / %d" % [gems_collected, gems_total]
