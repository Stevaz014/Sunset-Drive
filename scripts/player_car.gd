class_name PlayerCar
extends Node3D

const FERRARI_SCENE: PackedScene = preload("res://assets/models/ferrari.glb")

var body_pivot: Node3D
var wheels: Array[Node3D] = []
var front_wheels: Array[Node3D] = []
var flames: Array[MeshInstance3D] = []


func _ready() -> void:
	body_pivot = Node3D.new()
	add_child(body_pivot)

	var ferrari := FERRARI_SCENE.instantiate()
	# Three.js ferrari.glb is ~4.5m long; ensure it faces -Z (forward)
	ferrari.scale = Vector3.ONE * 1.05
	body_pivot.add_child(ferrari)

	# Locate wheel nodes for spinning & steering
	for wname in ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]:
		var w := ferrari.find_child(wname, true, false) as Node3D
		if w:
			wheels.append(w)
			if wname == "wheel_fl" or wname == "wheel_fr":
				front_wheels.append(w)

	# Headlight SpotLight3D illuminating the road ahead
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.94, 0.8)
	spot.light_energy = 5.0
	spot.spot_range = 52.0
	spot.spot_angle = 32.0
	spot.position = Vector3(0, 0.75, -2.1)
	spot.rotation_degrees = Vector3(-6.0, 0, 0)
	add_child(spot)

	# Turbo exhaust flames
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(0.23, 0.96, 1.0)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(0.23, 0.96, 1.0)
	flame_mat.emission_energy_multiplier = 3.8
	for fx in [-0.52, 0.52]:
		var cone := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.01
		cyl.bottom_radius = 0.1
		cyl.height = 0.65
		cone.mesh = cyl
		cone.material_override = flame_mat
		cone.position = Vector3(fx, 0.32, 2.35)
		cone.rotation_degrees.x = -90.0
		cone.visible = false
		body_pivot.add_child(cone)
		flames.append(cone)


func set_visuals(steer: float, _braking: bool, turbo: bool, speed: float, delta: float) -> void:
	body_pivot.rotation.z = lerpf(body_pivot.rotation.z, -steer * 0.075, 10.0 * delta)
	body_pivot.rotation.y = lerpf(body_pivot.rotation.y, -steer * 0.055, 10.0 * delta)

	for w in wheels:
		w.rotation.x -= speed * delta * 1.45
	for fw in front_wheels:
		fw.rotation.y = lerpf(fw.rotation.y, -steer * 0.28, 12.0 * delta)
	for f in flames:
		f.visible = turbo
		if turbo:
			f.scale.y = 0.8 + randf() * 0.5
