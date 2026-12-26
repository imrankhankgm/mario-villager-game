extends AnimatableBody3D
## Moving platform (#9): ping-pongs between two points, eased, with a short
## dwell at each end. Moved in _physics_process with sync_to_physics on, so a
## CharacterBody3D standing on it is carried along (Godot's platform velocity).
## main.gd sets the exported range/timing values before add_child().

var point_a := Vector3.ZERO
var point_b := Vector3.ZERO
var period := 7.0     # seconds for one full A -> B -> A cycle
var pause := 0.6      # dwell time at each end (seconds)
var phase := 0.0      # 0..1 offset into the cycle (stagger several platforms)
var t := 0.0

func _ready() -> void:
	sync_to_physics = true
	position = point_a

func _physics_process(delta: float) -> void:
	t += delta
	var travel := maxf(period - pause * 2.0, 0.001)
	var c := fmod(t + phase * period, period)
	var f := 0.0
	if c < pause:
		f = 0.0
	elif c < pause + travel:
		f = (c - pause) / travel
	elif c < pause * 2.0 + travel:
		f = 1.0
	else:
		f = 1.0 - (c - pause * 2.0 - travel) / travel
	f = f * f * (3.0 - 2.0 * f)   # smoothstep: ease out/in at both ends
	position = point_a.lerp(point_b, f)
