class_name TrafficManager
extends Node3D

const TRAFFIC_MODELS: Array[PackedScene] = [
	preload("res://assets/models/hatchback.glb"),
	preload("res://assets/models/taxi.glb"),
	preload("res://assets/models/delivery.glb"),
	preload("res://assets/models/truck.glb"),
]

var cars: Array[Dictionary] = []
var lanes: Array[float] = []


func _ready() -> void:
	lanes = [-RoadManager.ROAD_WIDTH / 3.0, 0.0, RoadManager.ROAD_WIDTH / 3.0]
	for i in range(12):
		var model_scene: PackedScene = TRAFFIC_MODELS[i % TRAFFIC_MODELS.size()]
		var inst := model_scene.instantiate() as Node3D
		# Kenney car models are ~2.75m long facing +Z or -Z; scale up to realistic ~4m size
		inst.scale = Vector3.ONE * 1.45
		inst.rotation_degrees.y = 180.0
		add_child(inst)
		cars.append({
			"node": inst,
			"dist": 80.0 + i * 42.0,
			"lane": lanes[i % lanes.size()],
			"speed": 22.0 + (i % 4) * 5.0,
			"near_missed": false,
		})


func reset_traffic(player_dist: float = 0.0) -> void:
	for i in range(cars.size()):
		cars[i]["dist"] = player_dist + 75.0 + i * 44.0
		cars[i]["lane"] = lanes[(i + randi() % 3) % lanes.size()]
		cars[i]["speed"] = 22.0 + randf() * 16.0
		cars[i]["near_missed"] = false


func step(dt: float, player_dist: float, player_offset: float, player_speed: float) -> Dictionary:
	var hit := false
	var near_miss := false

	for c in cars:
		c["dist"] += c["speed"] * dt
		if c["dist"] < player_dist - 22.0:
			c["dist"] = player_dist + 240.0 + randf() * 180.0
			c["lane"] = lanes[randi() % lanes.size()]
			c["speed"] = 22.0 + randf() * 18.0
			c["near_missed"] = false

		var d: float = c["dist"]
		var r0 := RoadManager.sample_road_at(d)
		var r1 := RoadManager.sample_road_at(d + 4.0)
		var node: Node3D = c["node"]
		node.position = Vector3(r0.x + c["lane"], r0.y, -d)
		node.rotation.y = PI + atan2(-(r1.x - r0.x), 4.0)
		node.rotation.x = -atan2(r1.y - r0.y, 4.0)

		var dz: float = abs(d - player_dist)
		var dx: float = abs(c["lane"] - player_offset)
		if dz < 3.6 and dx < 1.65:
			hit = true
			c["dist"] += 18.0
		elif not c["near_missed"] and dz < 4.5 and dx >= 1.65 and dx < 2.85 and player_speed > 32.0:
			c["near_missed"] = true
			near_miss = true

	return {"hit": hit, "near_miss": near_miss}
