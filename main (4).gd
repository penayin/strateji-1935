extends Node2D
# Harita 3: modern görünüm, akıcı kamera, canlı deniz.

const PALETTE = ["3f6c8f", "4f8a74", "8a6f9e", "a8834f", "5f7fa8", "9a5f6a", "6d8c52", "4b8d94"]
const FIXED = {"Turkey": "c4453f", "Germany": "66707a", "United Kingdom": "b9566b", "France": "4a6fc0", "Italy": "4f9460", "USSR": "a03c3c", "Soviet Union": "a03c3c", "United States": "3e88a8", "Japan": "c49a6c"}
const TR = {"Turkey": "Türkiye", "Germany": "Almanya", "United Kingdom": "Birleşik Krallık", "France": "Fransa", "Italy": "İtalya", "USSR": "Sovyetler Birliği", "United States": "ABD", "Japan": "Japonya", "China": "Çin", "Spain": "İspanya", "Greece": "Yunanistan", "Bulgaria": "Bulgaristan", "Poland": "Polonya", "Persia": "İran", "Iraq": "Irak", "Egypt": "Mısır", "Romania": "Romanya"}
const MONTHS = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
const SEA = """shader_type canvas_item;
varying vec2 w;
void vertex(){ w = VERTEX; }
void fragment(){
	float wave = sin(w.x*0.05 + TIME*0.6 + sin(w.y*0.04)*2.0) * sin(w.y*0.06 - TIME*0.4 + sin(w.x*0.03)*2.0);
	vec2 g = abs(fract(w/100.0) - 0.5);
	float grid = step(0.497, max(g.x, g.y));
	COLOR = vec4(vec3(0.035,0.085,0.14) + wave*0.012 + grid*0.025, 1.0);
}"""

var provs = []
var cities = []
var countries = {}
var camera: Camera2D
var overlay: Node2D
var sheet: PanelContainer
var bar: PanelContainer
var controls: HBoxContainer
var title: Label
var info: Label
var status: Label
var pick: Button
var touches = {}
var moved = 0.0
var velocity = Vector2.ZERO
var goal = null
var goal_zoom = 6.0
var selected = null
var clock = 0.0
var day = 0.0
var speed = 0
var player = ""
var money = 1000
var iron = 100

func project(lon, lat) -> Vector2:
	return Vector2(lon, -rad_to_deg(1.25 * asinh(tan(0.4 * deg_to_rad(lat))))) * 10.0

func points(flat) -> PackedVector2Array:
	var out = PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(project(flat[i], flat[i + 1]))
	return out

func shader(code) -> ShaderMaterial:
	var m = ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m

func _ready():
	Input.emulate_mouse_from_touch = true
	var sea = ColorRect.new()
	sea.position = Vector2(-3000, -2500)
	sea.size = Vector2(6000, 4500)
	sea.material = shader(SEA)
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sea)
	camera = Camera2D.new()
	camera.position = project(33, 40)
	camera.zoom = Vector2.ONE * 2.5
	add_child(camera)
	load_map()
	overlay = Node2D.new()
	overlay.draw.connect(draw_overlay)
	add_child(overlay)
	build_ui()

func load_map():
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/map.json"))
	if data == null:
		push_error("SCRIPT ERROR: data/map.json okunamadı")
		return
	var verts = PackedVector2Array()
	var colors = PackedColorArray()
	var lines = PackedVector2Array()
	for p in data.provs:
		var color = Color(FIXED.get(p.s, PALETTE[absi(hash(p.s)) % PALETTE.size()]))
		color = color.darkened((absi(hash(p.n)) % 4) * 0.05)
		var tris = PackedVector2Array()
		var box = Rect2()
		var center = Vector2.ZERO
		var best = 0.0
		for flat in p.r:
			var ring = points(flat)
			for i in Geometry2D.triangulate_polygon(ring):
				tris.append(ring[i])
				colors.append(color)
			var b = Rect2(ring[0], Vector2.ZERO)
			for v in ring:
				b = b.expand(v)
			box = b if best == 0.0 else box.merge(b)
			if b.get_area() > best:
				best = b.get_area()
				center = b.get_center()
		verts.append_array(tris)
		var outline = points(p.e)
		lines.append_array(outline)
		var land_name = TR.get(p.o, p.o)
		provs.append({"name": p.n, "land": land_name, "tris": tris, "box": box, "pos": center, "outline": outline, "factory": p.u})
		var c = countries.get_or_add(land_name, {"sum": Vector2.ZERO, "area": 0.0, "regions": 0, "factories": 0, "pos": Vector2.ZERO})
		c.sum += center * best
		c.area += best
		c.regions += 1
		c.factories += int(p.u)
	for c in countries.values():
		c.pos = c.sum / maxf(c.area, 0.001)
	for c in data.cities:
		cities.append({"name": c.n, "capital": c.c, "factory": c.u, "pos": project(c.x, c.y)})
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var coast = points(data.coast)
	var borders = points(data.borders)
	var glow = Node2D.new()
	glow.draw.connect(func():
		glow.draw_multiline(coast, Color(0.3, 0.75, 0.9, 0.08), 5.0)
		glow.draw_multiline(coast, Color(0.4, 0.85, 1.0, 0.22), 2.0))
	add_child(glow)
	var land = MeshInstance2D.new()
	land.mesh = mesh
	add_child(land)
	var edge = Node2D.new()
	edge.draw.connect(func():
		edge.draw_multiline(lines, Color(1, 1, 1, 0.22), -1.0)
		edge.draw_multiline(borders, Color(0.02, 0.04, 0.07, 0.95), 0.8)
		edge.draw_multiline(borders, Color(1.0, 0.9, 0.65, 0.9), 0.2)
		edge.draw_multiline(coast, Color(0.75, 0.93, 1.0, 0.7), -1.0))
	add_child(edge)

func label(pos, text, size, color, used, center) -> bool:
	var z = camera.zoom.x
	var font = ThemeDB.fallback_font
	var dim = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var off = Vector2(-dim.x / 2.0, size * 0.35) if center else Vector2(10, size * 0.35)
	var box = Rect2((pos - camera.position) * z + off - Vector2(0, size), dim).grow(6)
	for other in used:
		if other.intersects(box):
			return false
	used.append(box)
	overlay.draw_set_transform(pos, 0.0, Vector2.ONE / z)
	overlay.draw_string_outline(font, off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0.02, 0.04, 0.07, 0.8 * color.a))
	overlay.draw_string(font, off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	overlay.draw_set_transform(Vector2.ZERO)
	return true

func draw_overlay():
	var z = camera.zoom.x
	var half = get_viewport_rect().size / z / 2.0
	var view = Rect2(camera.position - half, half * 2.0)
	var used = []
	if selected != null:
		var pulse = 0.5 + 0.5 * sin(clock * 4.0)
		if selected.tris.size() > 0:
			for i in range(0, selected.tris.size(), 3):
				overlay.draw_primitive(selected.tris.slice(i, i + 3), PackedColorArray([Color(1, 1, 1, 0.1 + pulse * 0.12)]), PackedVector2Array())
		overlay.draw_multiline(selected.outline, Color(1, 0.8, 0.35, 0.35), (6.0 + pulse * 6.0) / z)
		overlay.draw_multiline(selected.outline, Color("ffe6a8"), 2.5 / z)
	if z < 6.0:
		for n in countries:
			var c = countries[n]
			if view.has_point(c.pos) and c.area * z * z > 9000.0:
				label(c.pos, n, 22, Color(1, 1, 1, clampf(6.0 - z, 0.0, 0.95)), used, true)
	var count = 0
	for city in cities:
		if count >= 40 or not view.has_point(city.pos):
			continue
		if (city.capital and z > 3.0) or (city.factory and z > 6.0) or z > 10.0:
			if label(city.pos, city.name, 16, Color("f2f5f8"), used, false):
				count += 1
				overlay.draw_circle(city.pos, 5.0 / z, Color("ffcf5c") if city.capital else Color("ffffff"))
				if city.factory:
					var wave = fmod(clock * 0.7, 1.0)
					overlay.draw_arc(city.pos, (6.0 + wave * 12.0) / z, 0, TAU, 24, Color(1.0, 0.7, 0.25, 1.0 - wave), 2.0 / z, true)

func box_style(radius) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.06, 0.09, 0.14, 0.93)
	s.border_color = Color(1.0, 0.85, 0.55, 0.35)
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(18)
	s.shadow_size = 20
	s.shadow_color = Color(0, 0, 0, 0.45)
	return s

func text_label(size, color) -> Label:
	var l = Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(color))
	return l

func button(text) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(76, 58)
	b.add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "pressed"]:
		var s = box_style(16)
		s.set_content_margin_all(10)
		if state == "pressed":
			s.bg_color = Color("8a6a2c")
		b.add_theme_stylebox_override(state, s)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

func build_ui():
	var layer = CanvasLayer.new()
	add_child(layer)
	bar = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", box_style(22))
	bar.position = Vector2(20, 16)
	layer.add_child(bar)
	status = text_label(22, "f2e7c9")
	bar.add_child(status)
	controls = HBoxContainer.new()
	controls.add_theme_constant_override("separation", 10)
	layer.add_child(controls)
	for item in [["II", 0], ["▶", 1], ["▶▶", 4]]:
		var b = button(item[0])
		b.pressed.connect(func(): speed = item[1])
		controls.add_child(b)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	sheet = PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", box_style(24))
	sheet.custom_minimum_size.x = 340
	sheet.visible = false
	layer.add_child(sheet)
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	sheet.add_child(column)
	title = text_label(30, "ffffff")
	column.add_child(title)
	info = text_label(20, "a9b8c8")
	column.add_child(info)
	pick = button("Bu ülkeyle oyna")
	pick.pressed.connect(func():
		player = selected.land
		speed = 1
		pick.visible = false)
	column.add_child(pick)

func show_sheet():
	title.text = selected.name
	var c = countries[selected.land]
	info.text = "%s\n%d eyalet · %d üretim merkezi%s" % [selected.land, c.regions, c.factories, "\nÜretim şehri" if selected.factory else ""]
	pick.visible = player == ""
	sheet.visible = true
	sheet.reset_size()
	var width = get_viewport_rect().size.x
	sheet.position = Vector2(width, 100)
	sheet.modulate.a = 0.0
	var t = create_tween().set_parallel()
	t.tween_property(sheet, "position:x", width - sheet.size.x - 20.0, 0.45).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	t.tween_property(sheet, "modulate:a", 1.0, 0.3)

func _process(delta):
	clock += delta
	var month = int(day / 30)
	day += delta * speed * 3.0
	if player != "" and int(day / 30) > month:
		money += countries[player].regions * 12
		iron += countries[player].factories * 8
	status.text = "%d %s %d" % [int(day) % 30 + 1, MONTHS[int(day / 30) % 12], 1935 + int(day / 360)]
	if player != "":
		status.text += "   •   %s   •   Para %d   •   Demir %d" % [player, money, iron]
	var k = 1.0 - exp(-7.0 * delta)
	if touches.size() < 2:
		camera.zoom = camera.zoom.lerp(Vector2.ONE * goal_zoom, k)
	if touches.is_empty():
		if goal != null:
			camera.position = camera.position.lerp(goal, k)
		else:
			camera.position += velocity * delta
			velocity *= exp(-4.0 * delta)
	camera.position = camera.position.clamp(Vector2(-1800, -1300), Vector2(1800, 900))
	overlay.queue_redraw()

func to_world(screen) -> Vector2:
	return camera.position + (screen - get_viewport_rect().size / 2.0) / camera.zoom.x

func on_ui(at) -> bool:
	for c in [bar, controls, sheet]:
		if c.visible and c.get_global_rect().has_point(at):
			return true
	return false

func _unhandled_input(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			if on_ui(event.position):
				return
			if touches.is_empty():
				moved = 0.0
			else:
				moved = 100.0
			touches[event.index] = event.position
			velocity = Vector2.ZERO
			goal = null
		elif touches.erase(event.index) and touches.is_empty() and moved < 20.0:
			velocity = Vector2.ZERO
			select(event.position)
	elif event is InputEventScreenDrag and touches.has(event.index):
		moved += event.relative.length()
		if touches.size() == 1:
			camera.position -= event.relative / camera.zoom.x
			velocity = -event.velocity / camera.zoom.x
		elif touches.size() == 2:
			var keys = touches.keys()
			var other = touches[keys[1] if keys[0] == event.index else keys[0]]
			var last = touches[event.index]
			var anchor = to_world((last + other) / 2.0)
			var factor = event.position.distance_to(other) / maxf(last.distance_to(other), 1.0)
			goal_zoom = clampf(camera.zoom.x * factor, 1.2, 40.0)
			camera.zoom = Vector2.ONE * goal_zoom
			camera.position += anchor - to_world((event.position + other) / 2.0)
		touches[event.index] = event.position

func select(screen):
	var pos = to_world(screen)
	selected = null
	for p in provs:
		if not p.box.has_point(pos):
			continue
		for i in range(0, p.tris.size(), 3):
			if Geometry2D.point_is_inside_triangle(pos, p.tris[i], p.tris[i + 1], p.tris[i + 2]):
				selected = p
				break
	if selected == null:
		sheet.visible = false
		return
	goal = selected.pos
	goal_zoom = maxf(goal_zoom, 8.0)
	show_sheet()
