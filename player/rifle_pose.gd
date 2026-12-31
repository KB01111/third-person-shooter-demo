extends SkeletonModifier3D

const WRISTS := [Vector3(-0.075, 0.065, -0.19), Vector3(0.075, -0.125, 0.017)]

# The imported character faces +Z. Both wrists follow a shared weapon frame.
@onready var player: Player = get_node("../../../..")
@onready var mount: Node3D = $"../GunBone"
var aim_weight := 0.0
var kick := 0.0
var fingers: Array[int] = []
var arms: Array[PackedInt32Array] = []


func _ready() -> void:
	for digit in ["index", "middle", "ring"]:
		for joint in ["02", "03"]:
			fingers.append(get_skeleton().find_bone("f_%s.%s.L" % [digit, joint]))
	for side in [".R", ".L"]:
		var chain := PackedInt32Array()
		for bone in ["upper_arm", "forearm", "hand"]:
			chain.append(get_skeleton().find_bone(bone + side))
		arms.append(chain)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	var aiming := player.current_animation == Player.Animations.STRAFE
	aim_weight = move_toward(aim_weight, float(aiming), delta * 7.0)
	kick = move_toward(kick, 0.0, delta * 7.0)
	var shoulder := (skeleton.get_bone_global_pose(arms[0][0]).origin +
			skeleton.get_bone_global_pose(arms[1][0]).origin) * 0.5
	if not player.player_input:
		return
	var pitch := lerpf(0.24, player.player_input.camera_rot.rotation.x, aim_weight)
	var frame := Basis(Vector3.UP, lerpf(0.76, 0.0, aim_weight)) * Basis(Vector3.RIGHT, pitch)
	var grip := shoulder + Vector3(-0.18, lerpf(-0.32, -0.15, aim_weight), 0.0)
	grip += frame.z * (0.43 - kick * 0.04)
	frame = frame.rotated(frame.x, -kick * 0.065)
	# Place the rifle in the intersection of the two arms' reachable volumes.
	# At steep angles a wrist can be too close to the shoulder to fold further.
	for iteration in 6:
		var adjusted := false
		for i in 2:
			var chain := arms[i]
			var a := skeleton.get_bone_global_pose(chain[0]).origin
			var b := skeleton.get_bone_global_pose(chain[1]).origin
			var c := skeleton.get_bone_global_pose(chain[2]).origin
			var upper := a.distance_to(b)
			var lower := b.distance_to(c)
			var offset: Vector3 = grip + frame * WRISTS[i] - a
			var distance := offset.length()
			var reach := clampf(distance, absf(upper-lower)+0.002, upper+lower-0.002)
			if not is_equal_approx(distance,reach):
				grip += (offset.normalized() if distance > 0 else frame.z) * (reach-distance)
				adjusted = true
		if not adjusted:
			break
	mount.transform = Transform3D(frame, grip)
	# Palm centers are ahead of the wrist on the negative local Y axis.
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var hand := Basis(-side * frame.y, -frame.z, side * frame.x)
		pose_arm(skeleton, arms[i], mount.transform * WRISTS[i], Vector3(side, -1, -0.3), hand)

	# Curl the open support fingers around the front of the vertical grip.
	for joint in fingers:
		var pose := skeleton.get_bone_global_pose(joint)
		pose.basis = pose.basis.rotated(-frame.y, 0.88)
		skeleton.set_bone_global_pose(joint, pose)


func pose_arm(sk: Skeleton3D, chain: PackedInt32Array, target: Vector3, pole: Vector3, hand: Basis) -> void:
	var a := sk.get_bone_global_pose(chain[0])
	var b := sk.get_bone_global_pose(chain[1])
	var c := sk.get_bone_global_pose(chain[2])
	var upper := b.origin - a.origin
	var lower := c.origin - b.origin
	var axis := a.origin.direction_to(target)
	var reach := clampf(a.origin.distance_to(target),
			absf(upper.length() - lower.length()) + 0.001, upper.length() + lower.length() - 0.001)
	var along := (upper.length_squared() - lower.length_squared() + reach * reach) / (2.0 * reach)
	var bend := pole.slide(axis).normalized() * sqrt(maxf(0, upper.length_squared() - along * along))
	var elbow := a.origin + axis * along + bend
	a.basis = Basis(Quaternion(upper.normalized(), a.origin.direction_to(elbow))) * a.basis
	sk.set_bone_global_pose(chain[0], a)
	b.origin = elbow
	b.basis = Basis(Quaternion(lower.normalized(), elbow.direction_to(a.origin + axis * reach))) * b.basis
	sk.set_bone_global_pose(chain[1], b)
	c.origin = a.origin + axis * reach
	c.basis = hand.scaled(c.basis.get_scale().abs())
	sk.set_bone_global_pose(chain[2], c)
