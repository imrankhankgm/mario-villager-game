extends CharacterBody3D

const SPEED := 7.0
const SPRINT := 11.0
const JUMP_VELOCITY := 8.0
const GRAVITY := 22.0
# Double jump (#10): one extra mid-air jump, reset on every landing.
const AIR_JUMPS := 1
const AIR_JUMP_VELOCITY := 7.6
const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.15

var yaw := 0.0
var pitch := -0.35

# Jump feel: coyote time + input buffering.
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var space_was_pressed := false
var air_jumps_left := AIR_JUMPS

# Footstep trigger (fires once per half-cycle of the walk stride).
var last_step_index := 0

# Sound players (streams created in tools/make_sfx.py).
var jump_player: AudioStreamPlayer
var footstep_player: AudioStreamPlayer

# Mario walk-cycle state (limbs are separate pivots in assets/mario.glb)
var walk_phase := 0.0
var swing_amp := 0.0
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var torso: Node3D
var head: Node3D
var mario: Node3D

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	mario = $Body/Mario
	# Keep the camera spring arm from colliding with our own capsule.
	var spring: SpringArm3D = $YawPivot/PitchPivot/SpringArm3D
	if spring:
		spring.add_excluded_object(get_rid())
	jump_player = AudioStreamPlayer.new()
	jump_player.stream = load("res://sfx/jump.wav") as AudioStream
	add_child(jump_player)
	footstep_player = AudioStreamPlayer.new()
	footstep_player.stream = load("res://sfx/footstep.wav") as AudioStream
	add_child(footstep_player)
	arm_l = mario.find_child("ArmL", true, false)
	arm_r = mario.find_child("ArmR", true, false)
	leg_l = mario.find_child("LegL", true, false)
	leg_r = mario.find_child("LegR", true, false)
	torso = mario.find_child("Torso", true, false)
	head = mario.find_child("Head", true, false)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.003
		pitch = clampf(pitch - event.relative.y * 0.003, -1.2, 0.3)
		$YawPivot.rotation.y = yaw
		$YawPivot/PitchPivot.rotation.x = pitch
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		get_tree().reload_current_scene()

func _physics_process(delta: float) -> void:
	# Coyote time: brief grace window after walking off a ledge.
	# Air jumps refill on every landing.
	var on_floor := is_on_floor()
	if on_floor:
		coyote_timer = COYOTE_TIME
		air_jumps_left = AIR_JUMPS
	else:
		coyote_timer -= delta
	# Jump buffering: a press slightly before landing still counts.
	var space_now := Input.is_physical_key_pressed(KEY_SPACE)
	if space_now and not space_was_pressed:
		jump_buffer_timer = JUMP_BUFFER_TIME
	space_was_pressed = space_now
	jump_buffer_timer -= delta
	if not on_floor:
		velocity.y -= GRAVITY * delta
	if jump_buffer_timer > 0.0:
		if coyote_timer > 0.0:
			# Ground jump (or coyote-time jump just after leaving a ledge).
			velocity.y = JUMP_VELOCITY
			jump_buffer_timer = 0.0
			coyote_timer = 0.0
			_play_jump(randf_range(0.95, 1.1))
		elif air_jumps_left > 0:
			# Double jump: one extra mid-air boost, a little higher pitched.
			air_jumps_left -= 1
			velocity.y = AIR_JUMP_VELOCITY
			jump_buffer_timer = 0.0
			_play_jump(1.25)
			_spawn_double_jump_puff()

	var input_dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): input_dir.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): input_dir.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): input_dir.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): input_dir.x += 1

	var speed := SPRINT if Input.is_physical_key_pressed(KEY_SHIFT) else SPEED
	var dir := (Basis(Vector3.UP, yaw) * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if dir.length() > 0.01:
		velocity.x = dir.x * speed * input_dir.length()
		velocity.z = dir.z * speed * input_dir.length()
		$Body.look_at(global_position + Vector3(dir.x, 0, dir.z), Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	move_and_slide()
	global_position.x = clampf(global_position.x, -19.0, 19.0)
	global_position.z = clampf(global_position.z, -19.0, 19.0)
	_animate_character(delta)

func _play_jump(pitch: float) -> void:
	if jump_player:
		jump_player.pitch_scale = pitch
		jump_player.play()

## Small white puff under the feet on a double jump (auto-freed).
func _spawn_double_jump_puff() -> void:
	var p := CPUParticles3D.new()
	p.amount = 14
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.4
	p.direction = Vector3(0, -1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -2.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var quad := BoxMesh.new()
	quad.size = Vector3.ONE * 0.08
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.92, 0.96, 1.0)
	m.emission_enabled = true
	m.emission = Color(0.7, 0.85, 1.0)
	m.emission_energy_multiplier = 0.9
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = m
	p.mesh = quad
	var host: Node = get_parent()
	if host == null:
		host = get_tree().root
	host.add_child(p)
	p.global_position = global_position + Vector3(0, 0.15, 0)
	p.emitting = true
	get_tree().create_timer(0.7).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free())

## Procedural Mario walk cycle: opposite arm/leg swing, body bob + lean,
## a jump pose in the air, and a gentle idle sway when standing still.
func _animate_character(delta: float) -> void:
	if arm_l == null or leg_l == null:
		return
	var hspeed := Vector2(velocity.x, velocity.z).length()
	var moving := is_on_floor() and hspeed > 0.4

	if not is_on_floor():
		# Jump pose: front leg bent, back leg trailing, one arm thrown up.
		leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.65, delta * 10.0)
		leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.45, delta * 10.0)
		arm_l.rotation.x = lerpf(arm_l.rotation.x, -2.5, delta * 8.0)
		arm_r.rotation.x = lerpf(arm_r.rotation.x, -0.8, delta * 8.0)
		arm_l.rotation.z = lerpf(arm_l.rotation.z, 0.35, delta * 8.0)
		arm_r.rotation.z = lerpf(arm_r.rotation.z, -0.35, delta * 8.0)
		mario.position.y = lerpf(mario.position.y, 0.0, delta * 10.0)
		if torso: torso.rotation.x = lerpf(torso.rotation.x, 0.05, delta * 8.0)
		if head: head.rotation.x = lerpf(head.rotation.x, -0.1, delta * 8.0)
		return

	# Swing grows/shrinks smoothly with movement; stride rate follows speed.
	var target_amp := clampf(hspeed / SPEED, 0.0, 1.35) if moving else 0.0
	swing_amp = lerpf(swing_amp, target_amp, clampf(delta * 8.0, 0.0, 1.0))
	if moving:
		walk_phase += delta * hspeed * 1.9
		# One footstep tap per half stride.
		var step_index := int(walk_phase / PI)
		if step_index != last_step_index:
			last_step_index = step_index
			if footstep_player:
				footstep_player.pitch_scale = randf_range(0.9, 1.15)
				footstep_player.play()
	var s := sin(walk_phase)
	var amp := swing_amp
	leg_l.rotation.x = s * 0.75 * amp
	leg_r.rotation.x = -s * 0.75 * amp
	arm_l.rotation.x = -s * 0.65 * amp
	arm_r.rotation.x = s * 0.65 * amp
	# Arms hang slightly out from the body, more so when running.
	arm_l.rotation.z = 0.10 + 0.10 * amp
	arm_r.rotation.z = -0.10 - 0.10 * amp

	# Bob twice per stride + lean into the run (extra when sprinting).
	mario.position.y = absf(cos(walk_phase)) * 0.055 * amp
	var lean := 0.06 * amp + (0.12 if hspeed > SPEED + 0.5 else 0.0)
	if torso: torso.rotation.x = lean + sin(walk_phase * 2.0) * 0.02 * amp
	if head:
		var t := Time.get_ticks_msec() / 1000.0
		head.rotation.x = -lean * 0.6 + (sin(t * 1.8) * 0.03 if not moving else 0.0)
		head.rotation.y = sin(walk_phase) * 0.06 * amp
