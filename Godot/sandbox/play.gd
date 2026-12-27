extends Node3D

const Tile = preload("res://sandbox/tile.gd")
const LIMIT = 96
const DUST_LIMIT = 8
const PALETTE = ["f47965", "ffbd55", "fff1cd", "45cbb8", "5168ba", "9c86ed"]
const LAYOUTS = ["螺旋糖塔", "双生星环", "彩虹拱廊", "四叶风车", "莓果蛋糕"]
var camera = Camera3D.new()
var ui = Control.new()
var font = SystemFont.new()
var pieces: Array[RigidBody3D] = []
var starts: Array[Transform3D] = []
var clouds: Array[CPUParticles3D] = []
var meshes = {}
var paint = ShaderMaterial.new()
var next_cloud = 0.0
var proxy_shape = BoxShape3D.new()
var layout = 0
var elapsed = -1.0
var awake = 0
var dust_count = 0
var yaw = 0.42
var elevation = 0.39
var radius = 23.0
var key_light = DirectionalLight3D.new()
var slow = false
var reduced = false
var original_time_scale: float
var original_msaa: int
var settled = false

# A non-colliding landing mat. Position it before releasing the mobile.
const MAT_RADIUS = 2.1
var mat_node = Node3D.new()
var score = 0
var records = {}
var challenge = false
var buttons = {}
var caught_paint = ShaderMaterial.new()

func _ready():
	original_time_scale = Engine.time_scale
	original_msaa = get_viewport().msaa_3d
	get_window().title = "浮糖岛  /  积木实验室"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Noto Sans CJK SC", "SimHei"])
	paint.shader = preload("res://sandbox/sugar.gdshader")
	caught_paint.shader = paint.shader
	caught_paint.set_shader_parameter("caught", true)
	proxy_shape.size = Vector3(0.954, 0.796, 0.832)
	make_stage()
	make_dust()
	make_mat()
	add_child(camera)
	camera.fov = 40
	move_camera()
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(draw_ui)
	make_controls()
	reset()

func shape(node: Node3D, mesh: Mesh, pos: Vector3, tone = ""):
	var visual = MeshInstance3D.new()
	visual.mesh = mesh
	if tone != "":
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(tone)
		mesh.material = mat
	node.add_child(visual)
	visual.position = pos
	return visual

func make_stage():
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	var sky_material = ShaderMaterial.new()
	sky_material.shader = preload("res://sandbox/night.gdshader")
	env.sky.sky_material = sky_material
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dce5ff")
	env.ambient_light_energy = 0.52
	camera.environment = env
	var light = key_light
	add_child(light)
	light.rotation_degrees = Vector3(-52, -32, 0)
	light.light_energy = 0.95
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 45
	var stage = StaticBody3D.new()
	add_child(stage)
	var col = CollisionShape3D.new()
	var cylinder = CylinderShape3D.new()
	cylinder.radius = 9.0
	cylinder.height = 0.6
	col.shape = cylinder
	stage.add_child(col)
	col.position.y = -0.3
	for i in 3:
		var disk = CylinderMesh.new()
		disk.top_radius = 9.0 - i * 0.23
		disk.bottom_radius = disk.top_radius
		disk.height = 0.6 if i == 0 else 0.24
		shape(stage, disk, Vector3.DOWN * [0.3, 0.72, 0.96][i], ["6796a7", "ffd183", "3d758f"][i])
	for r in [3.7, 6.1, 8.58]:
		var ring = TorusMesh.new()
		ring.inner_radius = r - 0.033
		ring.outer_radius = r + 0.033
		ring.rings = 96
		ring.ring_segments = 5
		shape(stage, ring, Vector3.DOWN * 0.02, "c7eddf")
	var tick = BoxMesh.new()
	tick.size = Vector3(0.08, 0.025, 0.32)
	var marks = MultiMeshInstance3D.new()
	var ticks = MultiMesh.new()
	ticks.transform_format = MultiMesh.TRANSFORM_3D
	ticks.instance_count = 48
	var gold = StandardMaterial3D.new()
	gold.albedo_color = Color("fef4c8")
	tick.material = gold
	ticks.mesh = tick
	for i in ticks.instance_count:
		var angle = TAU * i / ticks.instance_count
		var basis3 = Basis(Vector3.UP, angle)
		if i % 4 != 0:
			basis3 = basis3.scaled_local(Vector3(1, 1, 0.36))
		ticks.set_instance_transform(i, Transform3D(basis3, Vector3(0, 0, 8.2).rotated(Vector3.UP, angle)))
	marks.multimesh = ticks
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(marks)

func make_mat():
	add_child(mat_node)
	mat_node.position = Vector3(0, 0.04, 2.6)
	var plate = CylinderMesh.new()
	plate.top_radius = MAT_RADIUS
	plate.bottom_radius = MAT_RADIUS
	plate.height = 0.025
	shape(mat_node, plate, Vector3.ZERO, "f79865")
	for r in [MAT_RADIUS - 0.06, MAT_RADIUS * 0.68, MAT_RADIUS * 0.32]:
		var icing = TorusMesh.new()
		icing.inner_radius = r - 0.05
		icing.outer_radius = r + 0.05
		var stripe = shape(mat_node, icing, Vector3.ZERO, "fff3b3")
		stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat_node.hide()

func move_mat(key: Key):
	var axis = Vector3.ZERO
	match key:
		KEY_UP: axis = Vector3.FORWARD
		KEY_DOWN: axis = Vector3.BACK
		KEY_LEFT: axis = Vector3.LEFT
		KEY_RIGHT: axis = Vector3.RIGHT
	var p = mat_node.position + axis.rotated(Vector3.UP, yaw) * 0.42
	mat_node.position = p.slide(Vector3.UP).limit_length(8.9 - MAT_RADIUS) + Vector3.UP * 0.04

func count_landings(highlight := false) -> int:
	var total = 0
	for piece in pieces:
		var offset = (piece.position - mat_node.position).slide(Vector3.UP)
		if piece.visible and offset.length_squared() <= MAT_RADIUS * MAT_RADIUS:
			total += 1
			if highlight:
				piece.get_child(1).material_override = caught_paint
	return total

func _exit_tree():
	Engine.time_scale = original_time_scale
	get_viewport().msaa_3d = original_msaa

func make_dust():
	var puff = SphereMesh.new()
	puff.radial_segments = 6
	puff.rings = 3
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = mat
	var gradient = Gradient.new()
	gradient.colors = PackedColorArray([Color("ffce8ddd"), Color("fff7ef00")])
	gradient.add_point(0.24, Color("fff2d998"))
	var expansion = Curve.new()
	expansion.add_point(Vector2(0, 0.18))
	expansion.add_point(Vector2(0.45, 0.95))
	expansion.add_point(Vector2(1, 1))
	for i in DUST_LIMIT:
		var cloud = CPUParticles3D.new()
		cloud.emitting = false
		cloud.one_shot = true
		cloud.amount = 14
		cloud.lifetime = 0.85
		cloud.explosiveness = 0.86
		cloud.direction = Vector3.UP
		cloud.spread = 45
		cloud.initial_velocity_min = 1.8
		cloud.initial_velocity_max = 4.2
		cloud.gravity = Vector3.DOWN * 1.2
		cloud.scale_amount_min = 0.4
		cloud.scale_amount_max = 0.88
		cloud.color_ramp = gradient
		cloud.scale_amount_curve = expansion
		cloud.mesh = puff
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cloud)
		clouds.append(cloud)

func tile(center: Vector3, angle: float, tone: int, tilt := 0.0):
	if starts.size() + 2 > LIMIT:
		return
	var basis3 = Basis(Vector3.UP, angle) * Basis(Vector3.BACK, tilt)
	var variant = (starts.size() >> 1) % Tile.SEAMS.size()
	for side in [-1, 1]:
		var index = starts.size()
		var key = Vector3i(side, variant, tone)
		if not meshes.has(key):
			meshes[key] = Tile.mesh_for(side, variant, Color(PALETTE[tone]), paint)
		if index == pieces.size():
			var piece = RigidBody3D.new()
			piece.freeze = true
			piece.can_sleep = true
			piece.linear_damp = 0.28
			piece.angular_damp = 0.6
			var col = CollisionShape3D.new()
			col.shape = proxy_shape
			piece.add_child(col)
			shape(piece, meshes[key], Vector3.ZERO)
			add_child(piece)
			pieces.append(piece)
		var body = pieces[index]
		body.get_child(1).mesh = meshes[key]
		body.get_child(1).material_override = null
		var initial = Transform3D(basis3, center + basis3.x * (side * 0.484))
		starts.append(initial)
		body.freeze = true
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		body.transform = initial
		body.force_update_transform()
		body.show()

func reset():
	set_physics_process(false)
	elapsed = -1.0
	settled = false
	score = 0
	move_camera()
	awake = 0
	dust_count = 0
	next_cloud = 0.0
	for cloud in clouds:
		cloud.hide()
		cloud.emitting = false
	starts.clear()
	match layout:
		0, 1: rings()
		2: rainbow()
		3: pinwheel()
		4: cake()
	assert(starts.size() == LIMIT)
	update_controls()
	ui.queue_redraw()

func rainbow():
	for row in 6:
		for i in 8:
			var angle = (i + 0.5) * PI / 8.0
			var p = Vector3(5.7 * cos(angle), 1.0 + 5.7 * sin(angle), (row - 2.5) * 1.1)
			tile(p, 0, row, angle + PI * 0.5)

func pinwheel():
	for level in 4:
		for arm in 4:
			var angle = arm * PI / 2 + level * 0.46
			for i in 3:
				var p = Vector3(1.7 + i * 2.04, 1.45 + 1.5 * level, 0)
				tile(p.rotated(Vector3.UP, angle), angle, (arm + i) % PALETTE.size())

func cake():
	var tiers = [12, 10, 8, 6, 5, 4, 3]
	for tier in tiers.size():
		var count = tiers[tier]
		var r = 0.52 + 1.02 / tan(PI / count)
		for i in count:
			var angle = i * TAU / count + 0.3 * tier
			var p = Vector3(0, 1.35 + 0.92 * tier, r)
			tile(p.rotated(Vector3.UP, angle), angle, [0, 2, 5, 2, 0, 2, 0][tier])

func rings():
	var towers = 1 + layout
	var levels = 8 if layout == 0 else 6
	var count = 6 if layout == 0 else 4
	for level in levels:
		for tower in towers:
			for i in count:
				var angle = i * TAU / count + level * (0.31 if tower == 0 else -0.31)
				var pivot = Vector3((tower - layout * 0.5) * 5.2, 1.35 + level * 1.025, 0)
				var offset = Vector3(0, 0, 2.37 if layout == 0 else 1.78)
				tile(pivot + offset.rotated(Vector3.UP, angle), angle, (level + tower * 2 + i % 2) % PALETTE.size())

func _physics_process(dt):
	if elapsed < 0:
		return
	elapsed += dt
	if elapsed < 1.8:
		move_camera()
	var active = 0
	for i in starts.size():
		var body = pieces[i]
		if not body.visible:
			continue
		if body.freeze:
			if elapsed < starts[i].origin.y * 0.055:
				continue
			body.freeze = false
			body.sleeping = false
			# A playful wobble separates the two halves as the rings drop.
			var sign_x = -1.0 if i % 2 == 0 else 1.0
			body.linear_velocity = body.basis.x * sign_x * 1.18 + body.basis.z * sin(i * 3.8)
			body.angular_velocity = Vector3(cos(i), sign_x, sin(i)) * 2.3
		if body.sleeping:
			continue
		if body.position.y < -4.0:
			body.freeze = true
			body.hide()
			continue
		if elapsed >= next_cloud and dust_count < (4 if reduced else DUST_LIMIT) and absf(body.position.y - 0.52) < 0.14 and body.linear_velocity.y < -2.0:
			var cloud = clouds[dust_count]
			var outward = body.position.slide(Vector3.UP).normalized()
			cloud.position = body.position + outward * 0.8
			cloud.direction = (outward + Vector3.UP * 0.52).normalized()
			cloud.initial_velocity_max = clampf(-body.linear_velocity.y * 0.7, 3.5, 5.0)
			next_cloud = elapsed + 0.07
			cloud.show()
			cloud.emitting = true
			cloud.restart()
			dust_count += 1
		active += 1
	if awake != active:
		awake = active
		ui.queue_redraw()
	if elapsed > 1.0 and active == 0:
		settled = true
		if challenge:
			score = count_landings(true)
			records[layout] = maxi(records.get(layout, 0), score)
		set_physics_process(false)
		update_controls()
		ui.queue_redraw()

func move_camera():
	var focus = Vector3(0, lerpf(3.3, 1.0, smoothstep(0.38, 1.75, elapsed)), 0)
	camera.position = focus + Vector3(0, sin(elevation), cos(elevation)).rotated(Vector3.UP, yaw) * radius
	camera.look_at(focus)

func make_controls():
	var strip = HBoxContainer.new()
	ui.add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_top = -82
	strip.offset_bottom = -35
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 12)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key in [KEY_SPACE, KEY_R, KEY_TAB, KEY_G, KEY_S, KEY_C, KEY_HOME]:
		var button = Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.custom_minimum_size = Vector2(156, 44)
		button.add_theme_font_override("font", font)
		button.add_theme_font_size_override("font_size", 19)
		var primary = key == KEY_SPACE
		for state in ["normal", "hover", "pressed", "disabled"]:
			var panel = StyleBoxFlat.new()
			panel.set_corner_radius_all(11)
			var tint = Color("ffce84") if primary else Color("254563")
			if state == "hover":
				tint = tint.lightened(0.18)
			elif state == "pressed" or state == "disabled":
				tint = tint.darkened(0.24)
			panel.bg_color = tint
			button.add_theme_stylebox_override(state, panel)
			var prop = "font_color" if state == "normal" else "font_" + state + "_color"
			button.add_theme_color_override(prop, Color("182b42") if primary else Color("e7f3f8"))
		button.pressed.connect(act.bind(key))
		buttons[key] = button
		strip.add_child(button)

func update_controls():
	buttons[KEY_SPACE].text = "空格  再来一次" if settled else ("空格  松开积木" if elapsed < 0 else "正在下落")
	buttons[KEY_SPACE].disabled = not settled and elapsed >= 0
	buttons[KEY_R].text = "R  重置"
	buttons[KEY_TAB].text = "Tab  换造型"
	buttons[KEY_G].text = "G  退出挑战" if challenge else "G  接糖挑战"
	buttons[KEY_S].text = "S  恢复原速" if slow else "S  慢放"
	buttons[KEY_C].text = "C  切到精细" if reduced else "C  切到流畅"
	buttons[KEY_HOME].text = "Home  复位视角"

func act(key: Key):
	match key:
		KEY_SPACE:
			if settled:
				reset()
			if elapsed < 0:
				elapsed = 0.0
				set_physics_process(true)
				ui.queue_redraw()
		KEY_G:
			challenge = not challenge
			mat_node.visible = challenge
			reset()
		KEY_S:
			slow = not slow
			Engine.time_scale = original_time_scale * (0.35 if slow else 1.0)
			ui.queue_redraw()
		KEY_C:
			reduced = not reduced
			paint.set_shader_parameter("reduced", reduced)
			caught_paint.set_shader_parameter("reduced", reduced)
			key_light.shadow_enabled = not reduced
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED if reduced else original_msaa
			ui.queue_redraw()
		KEY_R:
			reset()
		KEY_TAB:
			layout = (layout + 1) % LAYOUTS.size()
			reset()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			layout = key - KEY_1
			reset()
		KEY_HOME:
			yaw = 0.42
			elevation = 0.39
			radius = 23.0
			move_camera()
		KEY_ESCAPE:
			get_tree().quit()
	update_controls()

func _input(event):
	if event is InputEventKey and event.pressed and event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		if challenge and elapsed < 0:
			move_mat(event.keycode)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		act(event.keycode)

func _unhandled_input(event):
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		yaw -= event.relative.x * 0.008
		elevation = clampf(elevation + event.relative.y * 0.006, 0.1, 1.38)
		move_camera()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT and challenge and elapsed < 0:
			var ray = camera.project_ray_normal(event.position)
			var hit = Plane(Vector3.UP, 0.0).intersects_ray(camera.global_position, ray)
			if hit != null and hit.length() <= 9.0:
				mat_node.position = hit.limit_length(8.9 - MAT_RADIUS) + Vector3.UP * 0.04
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			radius = clampf(radius + (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1), 12, 36)
			move_camera()

func draw_ui():
	var size = ui.size
	var status = "等待开始" if elapsed < 0 else ("已落定" if settled else "下落中")
	var cream = Color("fff1ca")
	var mint = Color("99e3da")
	ui.draw_string(font, Vector2(42, 54), "浮糖岛", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, cream)
	ui.draw_string(font, Vector2(43, 88), "0%d   /   %s" % [layout + 1, LAYOUTS[layout]], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, mint)
	ui.draw_string(font, Vector2(0, 50), "%s     ·     活动 %d / %d" % [status, awake, starts.size()], HORIZONTAL_ALIGNMENT_RIGHT, size.x - 42, 21, cream)
	var modes = ("慢放  0.35×" if slow else "原速  1×") + "     /     " + ("流畅" if reduced else "精细")
	ui.draw_string(font, Vector2(0, 84), modes, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 42, 19, mint)
	if challenge:
		var tip = "右键点选或用方向键移盘，猜哪里落糖最多" if elapsed < 0 else "糖盘已锁定，等待积木落定"
		if settled:
			tip = "接到 %d 块    ·    此造型最佳 %d 块    ·    R 再试" % [score, records[layout]]
		ui.draw_string(font, Vector2(0, 56), tip, HORIZONTAL_ALIGNMENT_CENTER, size.x, 23, cream)
	ui.draw_rect(Rect2(0, size.y - 92, size.x, 92), Color("10213bea"))
	ui.draw_string(font, Vector2(0, size.y - 11), "1–5  选择造型      左键拖动  旋转视角      滚轮  缩放      Esc  退出", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, mint)
