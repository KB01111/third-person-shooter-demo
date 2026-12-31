extends Node3D

# Service robots share their mesh library across streamed districts.
static var library := {}
const NAVY := "202e48"
const IVORY := "ffedcb"
const LED := "75ffef"

var occupation: int
var route: Transform3D
var phase: float
var stride := 0.0
var body := Node3D.new()
var limbs: Array[Node3D] = []


func setup(origin: Vector3, frame: Basis, side: int, start: float, job: int, paint: String) -> void:
	route = Transform3D(frame,origin+frame*Vector3(side*3.84,0.055,12.5))
	phase = (start-5.0)*PI/14.0 + (PI if side < 0 else 0.0)
	build(job,paint)
	_process(0)


func build(job: int, paint: String) -> void:
	occupation = job
	add_child(body)
	ellipsoid(body, Vector3(0,0.83,0), Vector3(0.27,0.34,0.2), paint)
	ellipsoid(body, Vector3(0,1.09,0), Vector3(0.22,0.09,0.2), NAVY)
	ellipsoid(body, Vector3(0,1.32,0), Vector3(0.33,0.3,0.29), IVORY)
	ellipsoid(body, Vector3(0,1.32,0.13), Vector3(0.295,0.23,0.2), NAVY)
	ellipsoid(body, Vector3(0,0.88,0.19), Vector3(0.07,0.07,0.025), LED)
	for sign_x in [-1,1]:
		ellipsoid(body, Vector3(sign_x*0.105,1.34,0.316), Vector3(0.036,0.064,0.02), LED)
		ellipsoid(body, Vector3(sign_x*0.32,1.31,0), Vector3(0.057,0.114,0.108), paint)
		ellipsoid(body,Vector3(sign_x*0.173,1.255,0.267),Vector3(0.04,0.014,0.024),paint)
		ellipsoid(body,Vector3(sign_x*0.37,1.31,0),Vector3(0.021,0.057,0.056),LED)
		var hip := joint(sign_x*0.13,0.59)
		ellipsoid(hip, Vector3(0,-0.23,0), Vector3(0.09,0.29,0.09), NAVY)
		ellipsoid(hip, Vector3(0,-0.47,0.046), Vector3(0.124,0.113,0.18), IVORY)
		var shoulder := joint(sign_x*0.286,0.99)
		ellipsoid(shoulder, Vector3(0,-0.155,0), Vector3(0.093,0.24,0.1), IVORY)
		ellipsoid(shoulder, Vector3(0,-0.39,0.04), Vector3(0.098,0.115,0.1), NAVY)
	match job:
		0: # Porters
			ellipsoid(body, Vector3(0,0.86,-0.23), Vector3(0.26,0.31,0.14), NAVY)
			ellipsoid(body, Vector3(0,1.54,0.085), Vector3(0.35,0.11,0.37), paint)
		1: # Surveyors
			ellipsoid(body, Vector3(0,1.64,0), Vector3(0.03,0.2,0.03), NAVY)
			ellipsoid(body, Vector3(0,1.84,0), Vector3.ONE*0.074, LED)
		2: # Gardeners
			for i in 5:
				var leaf := Basis(Vector3.UP,i*TAU/5)
				ellipsoid(body, Vector3.UP*1.61+leaf.z*0.125, Vector3(0.09,0.13,0.09), paint)


func joint(x: float, y: float) -> Node3D:
	var pivot := Node3D.new()
	body.add_child(pivot)
	pivot.position = Vector3(x,y,0)
	limbs.append(pivot)
	return pivot


func ellipsoid(parent: Node3D, offset: Vector3, radii: Vector3, color: String) -> void:
	if not library.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(color)
		material.roughness = 0.32
		material.emission_enabled = color == LED
		material.emission = Color(color)
		var mesh := SphereMesh.new()
		mesh.radius = 1
		mesh.height = 2
		mesh.radial_segments = 20
		mesh.rings = 7
		mesh.material = material
		library[color] = mesh
	var part := MeshInstance3D.new()
	part.mesh = library[color]
	part.position = offset
	part.scale = radii
	part.visibility_range_end = 58
	parent.add_child(part)


func _process(delta: float) -> void:
	phase += delta*0.18
	# A narrow ellipse separates outbound and returning foot traffic.
	position = route*Vector3(0.42*cos(phase),0,7*sin(phase))
	basis = route.basis*Basis(Vector3.UP,atan2(-0.42*sin(phase),7*cos(phase)))
	stride += delta*8.5*absf(cos(phase))
	body.position.y = 0.038*absf(sin(stride))
	for i in 4:
		limbs[i].rotation.x = sin(stride)*0.43*(1 if i == 0 or i == 3 else -1)
