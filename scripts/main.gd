extends Node3D

var car: Node3D
var camera: Camera3D
var speed := 0.0
var go_button: Button
var brake_button: Button
var left_button: Button
var right_button: Button
var speed_label: Label

const MAX_SPEED := 28.0
const ACCEL := 18.0
const TURN := 1.6

func _ready() -> void:
	_make_world()
	_make_car()
	_make_camera()
	_make_ui()

func _process(delta: float) -> void:
	var throttle := 0.0
	if go_button.button_pressed:
		throttle = 1.0
	if brake_button.button_pressed:
		throttle = -0.7
	speed = move_toward(speed, throttle * MAX_SPEED, ACCEL * delta)
	var steer := 0.0
	if left_button.button_pressed:
		steer += 1.0
	if right_button.button_pressed:
		steer -= 1.0
	if abs(speed) > 0.2:
		car.rotate_y(steer * TURN * delta * sign(speed))
	car.global_position += -car.global_transform.basis.z * speed * delta
	var target := car.global_position + Vector3(0, 7, 11).rotated(Vector3.UP, car.rotation.y)
	camera.global_position = camera.global_position.lerp(target, min(1.0, delta * 5.0))
	camera.look_at(car.global_position + Vector3(0, 1, 0), Vector3.UP)
	speed_label.text = "OPENWORLD RACING   |   SPEED %03d" % int(abs(speed) * 4.0)

func _make_world() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.72, 0.78)
	env.ambient_light_energy = 0.8
	env_node.environment = env
	add_child(env_node)

	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(260, 260)
	ground.mesh = ground_mesh
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.12, 0.36, 0.16)
	ground.material_override = grass
	ground.position.y = -0.12
	add_child(ground)

	var road := MeshInstance3D.new()
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(12, 0.18, 220)
	road.mesh = road_mesh
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.12, 0.13, 0.15)
	road.material_override = asphalt
	add_child(road)

	for i in range(-10, 11):
		var dash := MeshInstance3D.new()
		var dash_mesh := BoxMesh.new()
		dash_mesh.size = Vector3(0.22, 0.04, 3.0)
		dash.mesh = dash_mesh
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(1.0, 0.9, 0.65)
		dash.material_override = paint
		dash.position = Vector3(0, 0.12, i * 10)
		add_child(dash)

	for i in range(30):
		for side in [-1.0, 1.0]:
			var tree := _make_tree()
			tree.position = Vector3(side * (14.0 + float(i % 3) * 3.0), 0, -105.0 + i * 7.0)
			add_child(tree)

func _make_tree() -> Node3D:
	var tree := Node3D.new()
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.2
	trunk_mesh.bottom_radius = 0.3
	trunk_mesh.height = 2.0
	trunk.mesh = trunk_mesh
	var brown := StandardMaterial3D.new()
	brown.albedo_color = Color(0.28, 0.15, 0.07)
	trunk.material_override = brown
	trunk.position.y = 1.0
	tree.add_child(trunk)
	var leaves := MeshInstance3D.new()
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 1.3
	leaf_mesh.height = 2.5
	leaves.mesh = leaf_mesh
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.06, 0.28, 0.1)
	leaves.material_override = green
	leaves.position.y = 2.7
	tree.add_child(leaves)
	return tree

func _make_car() -> void:
	car = Node3D.new()
	add_child(car)
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(2.0, 0.65, 4.0)
	body.mesh = body_mesh
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.78, 0.045, 0.035)
	red.metallic = 0.55
	red.roughness = 0.3
	body.material_override = red
	body.position.y = 0.75
	car.add_child(body)

	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.55, 0.65, 1.8)
	cabin.mesh = cabin_mesh
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.06, 0.13, 0.2)
	glass.metallic = 0.35
	cabin.material_override = glass
	cabin.position = Vector3(0, 1.35, 0.15)
	car.add_child(cabin)

	for x in [-1.05, 1.05]:
		for z in [-1.3, 1.3]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.4
			wheel_mesh.bottom_radius = 0.4
			wheel_mesh.height = 0.25
			wheel.mesh = wheel_mesh
			wheel.rotation.z = PI / 2
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.02, 0.02, 0.025)
			wheel.material_override = rubber
			wheel.position = Vector3(x, 0.38, z)
			car.add_child(wheel)

func _make_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 7, 11)
	add_child(camera)
	camera.current = true
	camera.look_at(car.global_position, Vector3.UP)

func _make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	speed_label = Label.new()
	speed_label.position = Vector2(22, 18)
	speed_label.add_theme_font_size_override("font_size", 22)
	layer.add_child(speed_label)
	left_button = _button(layer, "LEFT", Vector2(22, -100), Vector2(100, 72), false)
	right_button = _button(layer, "RIGHT", Vector2(132, -100), Vector2(100, 72), false)
	brake_button = _button(layer, "BRAKE", Vector2(-238, -100), Vector2(105, 72), true)
	go_button = _button(layer, "GO", Vector2(-120, -100), Vector2(105, 72), true)

func _button(layer: CanvasLayer, label_text: String, pos: Vector2, button_size: Vector2, right_anchor: bool) -> Button:
	var b := Button.new()
	b.text = label_text
	b.size = button_size
	b.anchor_left = 1.0 if right_anchor else 0.0
	b.anchor_right = 1.0 if right_anchor else 0.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.position = pos
	b.add_theme_font_size_override("font_size", 20)
	layer.add_child(b)
	return b
