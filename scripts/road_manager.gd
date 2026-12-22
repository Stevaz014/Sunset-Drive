class_name RoadManager
extends Node3D

const ROAD_WIDTH := 14.0
const SEGMENT_LEN := 8.0
const VISIBLE_SEGMENTS := 70
const STAGE_LENGTH := 1400.0

const STAGES := [
	{"name": "COASTLINE", "sky_top": Color(0.07, 0.03, 0.15), "horizon": Color(1.0, 0.42, 0.29), "sun": Color(1.0, 0.55, 0.26), "stripe": Color(1.0, 0.18, 0.58)},
	{"name": "NEON PALMS", "sky_top": Color(0.04, 0.02, 0.13), "horizon": Color(0.9, 0.22, 0.61), "sun": Color(1.0, 0.24, 0.6), "stripe": Color(0.18, 0.95, 1.0)},
	{"name": "CANYON DUSK", "sky_top": Color(0.1, 0.05, 0.11), "horizon": Color(1.0, 0.65, 0.24), "sun": Color(1.0, 0.78, 0.34), "stripe": Color(1.0, 0.83, 0.32)},
	{"name": "MIDNIGHT BAY", "sky_top": Color(0.02, 0.03, 0.08), "horizon": Color(0.12, 0.3, 0.55), "sun": Color(0.23, 0.96, 1.0), "stripe": Color(1.0, 0.18, 0.58)},
]

var segments: Array[Node3D] = []
var arch_group: Node3D
var arch_mat: StandardMaterial3D
var ocean_mesh: MeshInstance3D
var ocean_mat: ShaderMaterial
var ground_mesh: MeshInstance3D
var sun_mesh: MeshInstance3D
var sun_mat: StandardMaterial3D


static func sample_road_at(dist: float) -> Vector2:
	var curve_x := sin(dist * 0.0042) * 18.0 + sin(dist * 0.0017 + 1.1) * 14.0
	var hill_y := sin(dist * 0.0055) * 3.2 + cos(dist * 0.0023) * 2.0
	return Vector2(curve_x, hill_y)


func _ready() -> void:
	var asphalt_tex := _create_asphalt_texture()
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_texture = asphalt_tex
	road_mat.roughness = 0.65
	road_mat.metallic = 0.12

	var curb_red := StandardMaterial3D.new()
	curb_red.albedo_color = Color(0.85, 0.15, 0.29)
	var curb_white := StandardMaterial3D.new()
	curb_white.albedo_color = Color(0.92, 0.94, 0.96)
	var dash_mat := StandardMaterial3D.new()
	dash_mat.albedo_color = Color(1.0, 0.82, 0.4)
	dash_mat.emission_enabled = true
	dash_mat.emission = Color(0.35, 0.24, 0.0)
	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_color = Color(0.7, 0.74, 0.81)
	rail_mat.metallic = 0.85
	rail_mat.roughness = 0.3

	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.33, 0.22, 0.16)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.11, 0.54, 0.35)
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.27, 0.3, 0.37)
	pole_mat.metallic = 0.75
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.94, 0.77)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.8, 0.44)
	lamp_mat.emission_energy_multiplier = 2.6

	# Ocean water shader
	ocean_mesh = MeshInstance3D.new()
	var ocean_plane := PlaneMesh.new()
	ocean_plane.size = Vector2(540, 940)
	ocean_mesh.mesh = ocean_plane
	ocean_mat = ShaderMaterial.new()
	ocean_mat.shader = _create_ocean_shader()
	ocean_mesh.material_override = ocean_mat
	ocean_mesh.position = Vector3(245, -4.4, -240)
	add_child(ocean_mesh)

	# Ground plane
	ground_mesh = MeshInstance3D.new()
	var g_plane := PlaneMesh.new()
	g_plane.size = Vector2(800, 940)
	ground_mesh.mesh = g_plane
	var g_mat := StandardMaterial3D.new()
	g_mat.albedo_color = Color(0.15, 0.1, 0.14)
	g_mat.roughness = 0.92
	ground_mesh.material_override = g_mat
	ground_mesh.position = Vector3(-180, -4.6, -240)
	add_child(ground_mesh)

	# Sunset disc
	sun_mesh = MeshInstance3D.new()
	var disc := SphereMesh.new()
	disc.radius = 36.0
	disc.height = 72.0
	sun_mesh.mesh = disc
	sun_mat = StandardMaterial3D.new()
	sun_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sun_mat.albedo_color = STAGES[0]["sun"]
	sun_mesh.material_override = sun_mat
	sun_mesh.position = Vector3(0, 26, -370)
	add_child(sun_mesh)

	# Build reusable road segments
	for i in range(VISIBLE_SEGMENTS):
		var seg := Node3D.new()
		var is_alt := (i % 2 == 0)

		var road := MeshInstance3D.new()
		var rbox := BoxMesh.new()
		rbox.size = Vector3(ROAD_WIDTH, 0.42, SEGMENT_LEN + 0.35)
		road.mesh = rbox
		road.material_override = road_mat
		road.position.y = -0.21
		seg.add_child(road)

		var curb_mat := curb_red if is_alt else curb_white
		for side in [-1.0, 1.0]:
			var curb := MeshInstance3D.new()
			var cbox := BoxMesh.new()
			cbox.size = Vector3(0.55, 0.46, SEGMENT_LEN + 0.3)
			curb.mesh = cbox
			curb.material_override = curb_mat
			curb.position = Vector3(side * (ROAD_WIDTH * 0.5 + 0.27), -0.18, 0)
			seg.add_child(curb)

			var rail := MeshInstance3D.new()
			var gbox := BoxMesh.new()
			gbox.size = Vector3(0.12, 0.22, SEGMENT_LEN + 0.3)
			rail.mesh = gbox
			rail.material_override = rail_mat
			rail.position = Vector3(side * (ROAD_WIDTH * 0.5 + 0.85), 0.54, 0)
			seg.add_child(rail)

		if is_alt:
			for lx in [-ROAD_WIDTH / 6.0, ROAD_WIDTH / 6.0]:
				var dash := MeshInstance3D.new()
				var dbox := BoxMesh.new()
				dbox.size = Vector3(0.18, 0.02, SEGMENT_LEN * 0.52)
				dash.mesh = dbox
				dash.material_override = dash_mat
				dash.position = Vector3(lx, 0.012, 0)
				seg.add_child(dash)

		if i % 3 == 0:
			var palm := _create_palm(trunk_mat, leaf_mat)
			palm.position = Vector3(-ROAD_WIDTH * 0.5 - 3.6 - (i % 2) * 1.5, 0, 0)
			palm.rotation.y = i * 0.9
			seg.add_child(palm)

		if i % 4 == 0:
			var lamp := _create_lamp(pole_mat, lamp_mat)
			lamp.position = Vector3(ROAD_WIDTH * 0.5 + 1.6, 0, 0)
			seg.add_child(lamp)

		add_child(seg)
		segments.append(seg)

	# Checkpoint Arch
	arch_group = Node3D.new()
	arch_mat = StandardMaterial3D.new()
	arch_mat.albedo_color = STAGES[0]["stripe"]
	arch_mat.emission_enabled = true
	arch_mat.emission = STAGES[0]["stripe"]
	arch_mat.emission_energy_multiplier = 1.8

	for side in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		var pbox := BoxMesh.new()
		pbox.size = Vector3(0.7, 7.8, 0.7)
		p.mesh = pbox
		p.material_override = pole_mat
		p.position = Vector3(side * (ROAD_WIDTH * 0.5 + 0.85), 3.9, 0)
		arch_group.add_child(p)

	var bar := MeshInstance3D.new()
	var bbox := BoxMesh.new()
	bbox.size = Vector3(ROAD_WIDTH + 3.2, 1.15, 0.9)
	bar.mesh = bbox
	bar.material_override = arch_mat
	bar.position = Vector3(0, 7.4, 0)
	arch_group.add_child(bar)
	add_child(arch_group)


func update_road(player_dist: float, stage_idx: int, elapsed: float) -> void:
	var base_seg := int(floor(player_dist / SEGMENT_LEN))
	for i in range(VISIBLE_SEGMENTS):
		var seg_idx := base_seg + i - 3
		var dist := seg_idx * SEGMENT_LEN
		var p0 := sample_road_at(dist)
		var p1 := sample_road_at(dist + SEGMENT_LEN)

		var seg := segments[i]
		seg.position = Vector3(p0.x, p0.y, -dist)
		seg.rotation.y = atan2(-(p1.x - p0.x), SEGMENT_LEN)
		seg.rotation.x = atan2(p1.y - p0.y, SEGMENT_LEN)

	var next_cp := (int(floor(player_dist / STAGE_LENGTH)) + 1) * STAGE_LENGTH
	var cp := sample_road_at(next_cp)
	arch_group.position = Vector3(cp.x, cp.y, -next_cp)

	ocean_mesh.position.z = -player_dist - 220.0
	ground_mesh.position.z = -player_dist - 220.0
	sun_mesh.position.z = -player_dist - 370.0
	sun_mesh.position.x = sample_road_at(player_dist).x * 0.5

	var st: Dictionary = STAGES[stage_idx % STAGES.size()]
	sun_mat.albedo_color = st["sun"]
	arch_mat.albedo_color = st["stripe"]
	arch_mat.emission = st["stripe"]
	ocean_mat.set_shader_parameter("u_time", elapsed)
	ocean_mat.set_shader_parameter("u_sun_color", st["sun"])
	ocean_mat.set_shader_parameter("u_sky_color", st["horizon"])


func _create_palm(trunk_mat: Material, leaf_mat: Material) -> Node3D:
	var tree := Node3D.new()
	var y := 0.0
	var x := 0.0
	for s in range(3):
		var seg := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.24 - s * 0.04
		cm.bottom_radius = 0.30 - s * 0.04
		cm.height = 2.2
		seg.mesh = cm
		seg.material_override = trunk_mat
		y += 1.05
		x -= s * 0.14
		seg.position = Vector3(x, y, 0)
		seg.rotation.z = 0.06 + s * 0.05
		tree.add_child(seg)
		y += 1.05

	for a in range(7):
		var frond := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.02
		fm.bottom_radius = 0.4
		fm.height = 3.0
		frond.mesh = fm
		frond.material_override = leaf_mat
		frond.position = Vector3(x - 0.15, y - 0.1, 0)
		frond.rotation.z = PI / 2.2
		frond.rotation.y = (float(a) / 7.0) * TAU
		tree.add_child(frond)
	return tree


func _create_lamp(pole_mat: Material, lamp_mat: Material) -> Node3D:
	var g := Node3D.new()
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.08
	pm.bottom_radius = 0.12
	pm.height = 5.6
	pole.mesh = pm
	pole.material_override = pole_mat
	pole.position.y = 2.8
	g.add_child(pole)

	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(1.6, 0.09, 0.09)
	arm.mesh = am
	arm.material_override = pole_mat
	arm.position = Vector3(-0.7, 5.5, 0)
	g.add_child(arm)

	var bulb := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.55, 0.1, 0.24)
	bulb.mesh = bm
	bulb.material_override = lamp_mat
	bulb.position = Vector3(-1.3, 5.42, 0)
	g.add_child(bulb)
	return g


func _create_asphalt_texture() -> ImageTexture:
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	img.fill(Color(0.14, 0.14, 0.18))
	for i in range(6000):
		var x := randi() % 256
		var y := randi() % 256
		var v := 0.1 + randf() * 0.1
		img.set_pixel(x, y, Color(v, v, v + 0.02))
	for y in range(256):
		for x in range(6, 11):
			img.set_pixel(x, y, Color(0.92, 0.94, 0.98))
		for x in range(245, 250):
			img.set_pixel(x, y, Color(0.92, 0.94, 0.98))
	return ImageTexture.create_from_image(img)


func _create_ocean_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;

uniform float u_time = 0.0;
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.55, 0.26);
uniform vec3 u_sky_color : source_color = vec3(1.0, 0.42, 0.29);

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	vec3 view_dir = normalize(cam_pos - v_world_pos);
	float w1 = sin(v_world_pos.x * 0.35 + u_time * 2.2) * cos(v_world_pos.z * 0.25 - u_time * 1.4);
	float w2 = sin(v_world_pos.x * 0.8 - u_time * 1.7 + v_world_pos.z * 0.4);
	vec3 n = normalize(vec3((w1 + w2) * 0.08, 1.0, w1 * 0.08));
	float fresnel = pow(1.0 - max(dot(view_dir, n), 0.0), 3.0);
	vec3 deep = vec3(0.03, 0.11, 0.22);
	vec3 col = mix(deep, u_sky_color * 0.65, clamp(fresnel, 0.0, 0.85));
	vec3 sun_dir = normalize(vec3(-0.15, 0.14, -1.0));
	vec3 half_v = normalize(sun_dir + view_dir);
	float spec = pow(max(dot(n, half_v), 0.0), 48.0);
	col += u_sun_color * spec * 1.4;
	ALBEDO = col;
}
"""
	return sh
