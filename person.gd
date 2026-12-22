extends Node3D
## Villager NPC: strolls the dirt embankment ringing the arena outside the
## walls. Movement is parametrised along the square ring's perimeter, so
## villagers walk edge-by-edge and turn at the corners instead of cutting
## across the grass between random targets.

const R := 26.5              # ring half-size (embankment centreline)
const SIDE := 2.0 * R        # length of one edge
const PERIM := 4.0 * SIDE    # full perimeter length
const WALK_Y := 0.7          # embankment top

var model_path := "res://assets/person_a.glb"  # set by main.gd before add_child

var visual: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D

var s_pos := 0.0             # position along the perimeter
var s_target := 0.0          # stretch endpoint along the perimeter
var dir_sign := 1.0          # +1 walks clockwise, -1 counter-clockwise
var speed := 1.3
var phase := 0.0

func _ready() -> void:
	visual = (load(model_path) as PackedScene).instantiate() as Node3D
	visual.scale = Vector3.ONE * 0.92
	add_child(visual)
	arm_l = visual.find_child("ArmL", true, false)
	arm_r = visual.find_child("ArmR", true, false)
	leg_l = visual.find_child("LegL", true, false)
	leg_r = visual.find_child("LegR", true, false)
	speed = randf_range(1.0, 1.6)
	s_pos = randf() * PERIM
	_pick_stretch()
	_apply_transform(Vector3.ZERO)

# Point on the ring centreline at perimeter distance s (y ignored).
func ring_point(s: float) -> Vector3:
	s = fposmod(s, PERIM)
	if s < SIDE:
		return Vector3(-R + s, 0.0, -R)
	if s < 2.0 * SIDE:
		return Vector3(R, 0.0, -R + (s - SIDE))
	if s < 3.0 * SIDE:
		return Vector3(R - (s - 2.0 * SIDE), 0.0, R)
	return Vector3(-R, 0.0, R - (s - 3.0 * SIDE))

# Choose the next stretch: 25-90m ahead, in a random direction.
func _pick_stretch() -> void:
	dir_sign = 1.0 if randf() < 0.5 else -1.0
	s_target = s_pos + dir_sign * randf_range(25.0, 90.0)

func _apply_transform(heading: Vector3) -> void:
	var p := ring_point(s_pos)
	p.y = WALK_Y
	global_position = p
	if heading.length_squared() > 0.0001:
		# Model faces Godot -Z (Blender +Y), matching look_at's forward.
		look_at(p + heading.normalized(), Vector3.UP)

func _process(delta: float) -> void:
	var to_go := s_target - s_pos
	var step := speed * delta
	if absf(to_go) <= step:
		s_pos = s_target
		_pick_stretch()
		to_go = s_target - s_pos
		step = 0.0
	s_pos += signf(to_go) * minf(absf(to_go), step)
	# Heading = direction of travel along the perimeter.
	var heading := dir_sign * (ring_point(s_pos + 0.1) - ring_point(s_pos - 0.1))
	heading.y = 0.0
	_apply_transform(heading)
	phase += delta * speed * 4.2
	var s := sin(phase)
	if leg_l: leg_l.rotation.x = s * 0.55
	if leg_r: leg_r.rotation.x = -s * 0.55
	if arm_l: arm_l.rotation.x = -s * 0.45
	if arm_r: arm_r.rotation.x = s * 0.45
	if visual: visual.position.y = absf(cos(phase)) * 0.04
