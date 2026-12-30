extends Node3D

# MOTORVERSE mobile driving prototype
const ROAD_WIDTH := 14.0
const ROAD_LENGTH := 1200.0
const MAX_SPEED := 48.0
const ACCELERATION := 18.0
const BRAKING := 32.0
const STEER_RATE := 1.65

var car: Node3D
var camera: Camera3D
var speed := 0.0
var distance_m := 0.0
var hud: Label
var go_button: Button
var brake_button: Button
var left_button: Button
var right_button: Button
var throttle_held := false
var brake_held := false
var left_held := false
var right_held := false
var traffic: Array[Node3D] = []
var finished := false
var status_label: Label

func _ready() -> void:
	_build_environment()
	_build_road()
	_build_city()
	_build_car()
	_build_traffic()
	_build_camera()
	_build_hud()
	_update_hud()

func _process(delta: float) -> void:
	if finished:
		return
	var throttle := 1.0 if throttle_held else 0.0
	var braking := brake_held
	var steer := float(right_held) - float(left_held)
	if braking:
		speed = move_toward(speed, 0.0, BRAKING * delta)
	else:
		speed = move_toward(speed, throttle * MAX_SPEED, ACCELERATION * delta)
	var ratio := clamp(speed / MAX_SPEED, 0.0, 1.0)
	car.rotate_y(-steer * STEER_RATE * (0.25 + ratio * 0.75) * delta)
	car.position += -car.global_transform.basis.z * speed * delta
	car.position.x = clamp(car.position.x, -5.2, 5.2)
	distance_m += speed * delta
	_update_traffic()
	_check_traffic_collision()
	if distance_m >= 1000.0:
		_finish_run("FINISH! 1 KM COMPLETE")
	_update_camera(delta)
	_update_hud()

func _mat(color: Color, roughness := 0.75, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	item.position = pos
	item.material_override = material
	parent.add_child(item)
	return item

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.16, 0.34, 0.62)
	sky_mat.sky_horizon_color = Color(0.72, 0.78, 0.82)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.76, 0.85)
	env.ambient_light_energy = 0.85
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)

func _build_road() -> void:
	_box(self, Vector3(360,0.3,ROAD_LENGTH), Vector3(0,-0.28,-ROAD_LENGTH*0.42), _mat(Color(0.12,0.29,0.13)))
	_box(self, Vector3(ROAD_WIDTH,0.18,ROAD_LENGTH), Vector3(0,-0.08,-ROAD_LENGTH*0.42), _mat(Color(0.075,0.085,0.10),0.95))
	var paint := _mat(Color(0.95,0.88,0.66),0.5)
	for side in [-1.0,1.0]:
		_box(self,Vector3(0.16,0.035,ROAD_LENGTH),Vector3(side*6.65,0.025,-ROAD_LENGTH*0.42),paint)
	for i in range(120):
		_box(self,Vector3(0.16,0.035,4.0),Vector3(0,0.03,-float(i)*10.0),paint)

func _build_city() -> void:
	var palette := [Color(0.48,0.53,0.58),Color(0.67,0.58,0.46),Color(0.38,0.48,0.54),Color(0.72,0.69,0.60)]
	for i in range(34):
		for side in [-1.0,1.0]:
			var building := Node3D.new()
			var h := 7.0 + float((i*13+int(side))%5)*3.2
			var w := 5.5 + float(i%3)*1.4
			var d := 7.0 + float(i%4)*2.0
			_box(building,Vector3(w,h,d),Vector3(0,h/2.0,0),_mat(palette[i%palette.size()]))
			var window_mat := _mat(Color(0.12,0.22,0.30),0.28,0.25)
			for floor in range(1,int(h/2.5)):
				for col in range(2):
					_box(building,Vector3(0.85,0.95,0.06),Vector3(-w*0.25+col*w*0.5,float(floor)*2.3,d/2.0+0.035),window_mat)
			building.position = Vector3(side*(14.0+float(i%3)*7.0),0,-25.0-float(i)*28.0)
			add_child(building)
	for i in range(45):
		for side in [-1.0,1.0]:
			var tree := Node3D.new()
			var trunk := MeshInstance3D.new()
			var tm := CylinderMesh.new()
			tm.top_radius = 0.16
			tm.bottom_radius = 0.22
			tm.height = 2.0
			trunk.mesh = tm
			trunk.position.y = 1.0
			trunk.material_override = _mat(Color(0.24,0.12,0.06))
			tree.add_child(trunk)
			var crown := MeshInstance3D.new()
			var cm := SphereMesh.new()
			cm.radius = 1.25
			cm.height = 2.4
			crown.mesh = cm
			crown.position.y = 2.7
			crown.material_override = _mat(Color(0.055,0.22,0.075))
			tree.add_child(crown)
			tree.position = Vector3(side*(9.0+float(i%2)*1.4),0,-12.0-float(i)*24.0)
			add_child(tree)

func _build_car() -> void:
	car = Node3D.new()
	add_child(car)
	var paint := _mat(Color(0.72,0.025,0.018),0.24,0.72)
	var glass := _mat(Color(0.035,0.10,0.16),0.18,0.45)
	var rubber := _mat(Color(0.012,0.014,0.018),0.9)
	var chrome := _mat(Color(0.55,0.58,0.62),0.22,0.85)
	_box(car,Vector3(2.05,0.62,4.25),Vector3(0,0.72,0),paint)
	_box(car,Vector3(1.62,0.72,1.95),Vector3(0,1.36,0.18),glass)
	_box(car,Vector3(1.95,0.16,0.8),Vector3(0,0.48,-1.72),paint)
	for x in [-1.08,1.08]:
		for z in [-1.35,1.35]:
			var wheel := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.43
			wm.bottom_radius = 0.43
			wm.height = 0.28
			wheel.mesh = wm
			wheel.rotation.z = PI/2.0
			wheel.position = Vector3(x,0.43,z)
			wheel.material_override = rubber
			car.add_child(wheel)
			var hub := MeshInstance3D.new()
			var hm := CylinderMesh.new()
			hm.top_radius = 0.19
			hm.bottom_radius = 0.19
			hm.height = 0.30
			hub.mesh = hm
			hub.rotation.z = PI/2.0
			hub.position = Vector3(x*1.01,0.43,z)
			hub.material_override = chrome
			car.add_child(hub)


func _build_traffic() -> void:
	var paints := [_mat(Color(0.08,0.28,0.78),0.3,0.45),_mat(Color(0.9,0.72,0.04),0.3,0.4),_mat(Color(0.12,0.48,0.24),0.3,0.4)]
	for i in range(12):
		var npc := Node3D.new()
		add_child(npc)
		var lane := [-3.5,0.0,3.5][i%3]
		npc.position = Vector3(lane,0.0,-45.0-float(i)*72.0)
		_box(npc,Vector3(1.9,0.62,3.8),Vector3(0,0.72,0),paints[i%paints.size()])
		_box(npc,Vector3(1.45,0.62,1.55),Vector3(0,1.30,0.12),_mat(Color(0.07,0.12,0.18),0.2,0.3))
		traffic.append(npc)

func _update_traffic() -> void:
	for npc in traffic:
		if npc.position.z > car.position.z + 28.0:
			npc.position.z -= 900.0

func _check_traffic_collision() -> void:
	for npc in traffic:
		if absf(npc.position.z-car.position.z) < 3.1 and absf(npc.position.x-car.position.x) < 2.0:
			_finish_run("CRASH!  Tap RESTART")
			return

func _finish_run(message: String) -> void:
	finished = true
	speed = 0.0
	throttle_held = false
	brake_held = false
	left_held = false
	right_held = false
	if status_label:
		status_label.text = message

func _restart_run() -> void:
	finished = false
	speed = 0.0
	distance_m = 0.0
	car.position = Vector3.ZERO
	car.rotation = Vector3.ZERO
	for i in range(traffic.size()):
		traffic[i].position = Vector3([-3.5,0.0,3.5][i%3],0.0,-45.0-float(i)*72.0)
	if status_label:
		status_label.text = "DODGE TRAFFIC • REACH 1 KM"

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0,6.5,10.5)
	camera.fov = 72.0
	add_child(camera)
	camera.current = true
	camera.look_at(car.position+Vector3(0,0.8,0),Vector3.UP)

func _update_camera(delta: float) -> void:
	var desired := car.global_position+Vector3(0,6.5,10.5).rotated(Vector3.UP,car.rotation.y)
	camera.global_position = camera.global_position.lerp(desired,min(1.0,delta*5.0))
	camera.look_at(car.global_position+Vector3(0,0.9,0),Vector3.UP)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18,16)
	panel.custom_minimum_size = Vector2(310,64)
	layer.add_child(panel)
	hud = Label.new()
	hud.add_theme_font_size_override("font_size",19)
	panel.add_child(hud)
	left_button = _make_button(layer,"◀",Vector2(22,-112),Vector2(92,82),false)
	right_button = _make_button(layer,"▶",Vector2(124,-112),Vector2(92,82),false)
	brake_button = _make_button(layer,"BRAKE",Vector2(-236,-112),Vector2(104,82),true)
	go_button = _make_button(layer,"GO",Vector2(-120,-112),Vector2(104,82),true)
	status_label = Label.new()
	status_label.text = "DODGE TRAFFIC • REACH 1 KM"
	status_label.position = Vector2(420,22)
	status_label.add_theme_font_size_override("font_size",22)
	layer.add_child(status_label)
	var restart_button := _make_button(layer,"RESTART",Vector2(-120,-205),Vector2(120,54),true)
	restart_button.button_down.connect(_restart_run)
	left_button.button_down.connect(func(): left_held = true)
	left_button.button_up.connect(func(): left_held = false)
	right_button.button_down.connect(func(): right_held = true)
	right_button.button_up.connect(func(): right_held = false)
	brake_button.button_down.connect(func(): brake_held = true)
	brake_button.button_up.connect(func(): brake_held = false)
	go_button.button_down.connect(func(): throttle_held = true)
	go_button.button_up.connect(func(): throttle_held = false)

func _make_button(layer: CanvasLayer, caption: String, pos: Vector2, size: Vector2, right_anchor: bool) -> Button:
	var b := Button.new()
	b.text = caption
	b.size = size
	b.anchor_left = 1.0 if right_anchor else 0.0
	b.anchor_right = 1.0 if right_anchor else 0.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.position = pos
	b.add_theme_font_size_override("font_size",22)
	layer.add_child(b)
	return b

func _update_hud() -> void:
	if hud:
		hud.text = "MOTORVERSE   •   %03d KM/H\nDISTANCE   %05d M" % [int(speed*3.6),int(distance_m)]
