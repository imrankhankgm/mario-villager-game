extends CharacterBody3D
## Fire-spitting dragon: hovers after the player, flaps its wings, and
## spits fireballs. Touching the dragon (or a fireball) hits the player
## via the `hit_player` signal (handled in main.gd: respawn + gem scatter).

signal hit_player

const SPEED := 3.6            # slower than walk (7) so the player can escape
const STOP_DIST := 4.6        # hover distance from the player
const ATTACK_RANGE := 10.0
const SPIT_INTERVAL := 5.0
const TELEGRAPH_TIME := 0.9   # time to dodge after the jaw-open tell
const FIREBALL_SPEED := 10.0
const AIM_LEAD := 0.12        # only slight prediction of player movement
const AIM_SPREAD := 0.7       # random miss offset (metres) per shot

var target: Node3D          # the player, set by main.gd before add_child
var visual: Node3D
var head: Node3D
var jaw: Node3D
var wing_l: Node3D
var wing_r: Node3D
var tail: Node3D
var mouth: Node3D
var mouth_flame: CPUParticles3D

var spit_timer := 3.5       # grace period after spawning before first spit
var telegraph := 0.0        # >0 while rearing back to spit
var flap_phase := 0.0
var hit_cooldown := 0.0     # prevents signal spam while overlapping player
var fireballs: Array = []   # {area, vel, life}

func _ready() -> void:
	add_to_group("dragon")
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new(); shape.radius = 0.9
	col.shape = shape
	col.position = Vector3(0, 1.05, 0)
	add_child(col)

	visual = (load("res://assets/dragon.glb") as PackedScene).instantiate() as Node3D
	add_child(visual)
	head = visual.find_child("Head", true, false)
	jaw = visual.find_child("Jaw", true, false)
	wing_l = visual.find_child("WingL", true, false)
	wing_r = visual.find_child("WingR", true, false)
	tail = visual.find_child("Tail", true, false)
	mouth = visual.find_child("Mouth", true, false)

	# Small flame cone at the mouth, shown only during the telegraph.
	mouth_flame = CPUParticles3D.new()
	mouth_flame.amount = 22
	mouth_flame.lifetime = 0.35
	mouth_flame.direction = Vector3(0, 0, -1)
	mouth_flame.spread = 14.0
	mouth_flame.initial_velocity_min = 4.0
	mouth_flame.initial_velocity_max = 7.0
	mouth_flame.gravity = Vector3.ZERO
	mouth_flame.scale_amount_min = 0.6
	mouth_flame.scale_amount_max = 1.3
	var quad := BoxMesh.new(); quad.size = Vector3.ONE * 0.09
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.45, 0.08)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.35, 0.02)
	m.emission_energy_multiplier = 3.0
	quad.material = m
	mouth_flame.mesh = quad
	mouth_flame.emitting = false
	if mouth:
		mouth.add_child(mouth_flame)

func _physics_process(delta: float) -> void:
	if target == null:
		return
	hit_cooldown = maxf(hit_cooldown - delta, 0.0)
	var to_player := target.global_position - global_position
	var dist := Vector2(to_player.x, to_player.z).length()

	# Hover-follow: close in until STOP_DIST, hold height above the ground.
	var desired_y := clampf(target.global_position.y + 1.4, 2.1, 4.5)
	var wish := Vector3.ZERO
	if dist > STOP_DIST:
		wish = Vector3(to_player.x, 0, to_player.z).normalized() * SPEED
	elif dist < STOP_DIST - 1.2:
		wish = Vector3(-to_player.x, 0, -to_player.z).normalized() * SPEED * 0.5
	velocity.x = lerpf(velocity.x, wish.x, delta * 2.5)
	velocity.z = lerpf(velocity.z, wish.z, delta * 2.5)
	velocity.y = clampf((desired_y - global_position.y) * 3.0, -4.0, 4.0)
	move_and_slide()
	global_position.x = clampf(global_position.x, -18.5, 18.5)
	global_position.z = clampf(global_position.z, -18.5, 18.5)

	# Face the player (look_at points -Z at target; model faces -Z in Godot).
	if dist > 0.4:
		var look_pos := global_position + Vector3(to_player.x, 0, to_player.z)
		if look_pos.distance_squared_to(global_position) > 0.01:
			look_at(look_pos, Vector3.UP)

	_animate(delta)
	_update_spitting(delta, dist)
	_update_fireballs(delta)
	_watch_player()

## CharacterBody3D has no body_entered signal, so poll overlap for the
## touch penalty (cheap: one distance check per physics frame).
func _watch_player() -> void:
	if hit_cooldown > 0.0:
		return
	var d := global_position.distance_to(target.global_position + Vector3(0, 0.9, 0))
	if d < 1.45:
		hit_cooldown = 1.5
		hit_player.emit()

func _animate(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	flap_phase += delta * 9.0
	var flap := sin(flap_phase) * 0.55
	if wing_l: wing_l.rotation.z = 0.25 + flap
	if wing_r: wing_r.rotation.z = -0.25 - flap
	if tail: tail.rotation.y = sin(t * 2.2) * 0.22
	if visual: visual.position.y = sin(t * 3.0) * 0.08
	# Head: rears back during telegraph, lunges forward on the spit.
	if head:
		var rear := -0.35 if telegraph > 0.0 else 0.0
		head.rotation.x = lerpf(head.rotation.x, rear, delta * 10.0)
	if jaw:
		var open := 0.55 if telegraph > 0.0 else maxf(0.0, sin(t * 1.7) * 0.08)
		jaw.rotation.x = lerpf(jaw.rotation.x, open, delta * 12.0)

func _update_spitting(delta: float, dist: float) -> void:
	if telegraph > 0.0:
		telegraph -= delta
		if mouth_flame: mouth_flame.emitting = true
		if telegraph <= 0.0:
			if mouth_flame: mouth_flame.emitting = false
			_spit_fireball()
			spit_timer = SPIT_INTERVAL * randf_range(0.9, 1.5)
		return
	spit_timer -= delta
	if spit_timer <= 0.0 and dist <= ATTACK_RANGE and dist > 1.8:
		telegraph = TELEGRAPH_TIME

func _spit_fireball() -> void:
	if mouth == null or target == null:
		return
	var area := Area3D.new()
	var col := CollisionShape3D.new()
	var s := SphereShape3D.new(); s.radius = 0.35
	col.shape = s
	area.add_child(col)
	var mesh_inst := MeshInstance3D.new()
	var ball := SphereMesh.new(); ball.radius = 0.32; ball.height = 0.64
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.42, 0.05)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.32, 0.0)
	m.emission_energy_multiplier = 4.0
	ball.material = m
	mesh_inst.mesh = ball
	area.add_child(mesh_inst)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.45, 0.1)
	light.light_energy = 2.0
	light.omni_range = 4.0
	area.add_child(light)
	area.position = mouth.global_position + -global_transform.basis.z * 0.8
	# Aim roughly at the player, with only slight movement prediction
	# and a random offset so strafing/dodging actually works.
	var aim := target.global_position + Vector3(0, 0.9, 0)
	if target is CharacterBody3D:
		aim += (target as CharacterBody3D).velocity * AIM_LEAD
	aim += Vector3(randf_range(-AIM_SPREAD, AIM_SPREAD), randf_range(-0.3, 0.3), randf_range(-AIM_SPREAD, AIM_SPREAD))
	var dir := (aim - area.position).normalized()
	var host: Node = get_parent()
	if host == null:
		host = get_tree().root
	host.add_child(area)
	area.body_entered.connect(_on_fireball_body.bind(area))
	fireballs.append({"area": area, "vel": dir * FIREBALL_SPEED, "life": 4.0})

func _on_fireball_body(body: Node3D, area: Area3D) -> void:
	if body == self or body.is_in_group("dragon"):
		return
	if body.is_in_group("player") and hit_cooldown <= 0.0:
		hit_cooldown = 1.5
		hit_player.emit()
	_free_fireball(area)

func _update_fireballs(delta: float) -> void:
	for fb in fireballs.duplicate():
		var area: Area3D = fb.area
		if not is_instance_valid(area):
			fireballs.erase(fb)
			continue
		fb.life -= delta
		area.position += fb.vel * delta
		area.rotation.y += delta * 6.0
		if fb.life <= 0.0:
			_free_fireball(area)

func _free_fireball(area: Area3D) -> void:
	fireballs = fireballs.filter(func(fb): return fb.area != area)
	if is_instance_valid(area):
		area.queue_free()
