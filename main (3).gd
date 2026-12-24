extends Node2D
# Harita 2: iller, 1930'lar sınırları, akıcı kamera, canlı deniz.

const PALETTE = ["8c7b5a", "687a62", "8a6258", "5d7280", "7b6a7e", "947a4e", "57766f", "7f7f62"]
const FIXED = {"Turkey": "a8463c", "Germany": "59605c", "United Kingdom": "a5606a", "France": "4f6f99",
	"Italy": "5f8a55", "USSR": "8e3b35", "Soviet Union": "8e3b35", "United States": "4a7c8c", "Japan": "b8a58a"}
const TR = {"Turkey": "Türkiye", "Germany": "Almanya", "United Kingdom": "Birleşik Krallık", "France": "Fransa",
	"Italy": "İtalya", "USSR": "Sovyetler Birliği", "Soviet Union": "Sovyetler Birliği", "United States": "ABD",
	"Japan": "Japonya", "China": "Çin", "Spain": "İspanya", "Greece": "Yunanistan", "Bulgaria": "Bulgaristan",
	"Poland": "Polonya", "Iran": "İran", "Persia": "İran", "Iraq": "Irak", "Egypt": "Mısır", "Romania": "Romanya"}
const SEA = """shader_type canvas_item;
varying vec2 w;
void vertex(){ w = VERTEX; }
void fragment(){
	float a = sin(w.x*0.045 + TIME*0.7 + sin(w.y*0.03)*2.0);
	float b = sin(w.y*0.07 - TIME*0.5 + sin(w.x*0.021)*3.0);
	COLOR = vec4(vec3(0.055,0.115,0.155) + smoothstep(0.7,2.0,a+b)*0.035, 1.0);
}"""
const VIGNETTE = """shader_type canvas_item;
void fragment(){ COLOR = vec4(0.0,0.0,0.0, smoothstep(0.35,0.85,distance(UV,vec2(0.5)))*0.6); }"""

var provs = []
var cities = []
var countries = {}  # ad -> {sum, area, pos, count}
var camera: Camera2D
var overlay: Node2D
var panel: PanelContainer
var title: Label
var info: Label
var touches = {}
var moved = 0.0
var multi = false
var velocity = Vector2.ZERO
var target = null
var target_zoom = 6.0
var selected = null
var clock = 0.0
var player = ""
var money = 1000
var iron = 100
var day = 0.0
var speed = 0
var top: Label
var pick: Button
const MONTHS = ["Ocak","Şubat","Mart","Nisan","Mayıs","Haziran","Temmuz","Ağustos","Eylül","Ekim","Kasım","Aralık"]
const LAND = """shader_type canvas_item;
varying vec2 w;
uniform sampler2D paper : repeat_enable, hint_default_white;
void vertex(){ w = VERTEX; }
void fragment(){
	float n = fract(sin(dot(floor(w*3.0), vec2(12.9,78.2)))*43758.5);
	float light = 0.95 + 0.1*sin(w.x*0.09+sin(w.y*0.07)*2.0)*sin(w.y*0.11);
	COLOR.rgb *= light * (0.97 + 0.06*n) * mix(vec3(1.0), texture(paper, w/90.0).rgb*1.15, 0.7);
}"""
const CLOUD = """shader_type canvas_item;
float h(vec2 p){ return fract(sin(dot(p, vec2(41.3,289.1)))*43758.5); }
float n(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x), mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x), f.y); }
void fragment(){ vec2 p = UV*vec2(7.0,4.0) + vec2(TIME*0.03, 0.0);
	float c = n(p)*0.6 + n(p*2.7)*0.3 + n(p*7.0)*0.1;
	COLOR = vec4(0.8,0.85,0.9, smoothstep(0.62,0.9,c)*0.16); }"""
var ripple = Vector2.ZERO
var ripple_t = 9.0

func project(lon: float, lat: float) -> Vector2:
	return Vector2(lon, -rad_to_deg(1.25 * asinh(tan(0.4 * deg_to_rad(lat))))) * 10.0

var coast_line: PackedVector2Array

func _points(flat) -> PackedVector2Array:
	var out = PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(project(flat[i], flat[i + 1]))
	return out

func _ready():
	Input.emulate_mouse_from_touch = true
	_add_sea()
	_load_map()
	overlay = Node2D.new()
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	camera = Camera2D.new()
	camera.position = project(33, 40)
	camera.zoom = Vector2.ONE * 3.0  # açılışta Türkiye'ye yaklaşır
	add_child(camera)
	_build_ui()

func _shader(code: String) -> ShaderMaterial:
	var m = ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m

func _add_sea():
	var sea = ColorRect.new()
	sea.position = Vector2(-3000, -2500)
	sea.size = Vector2(6000, 4500)
	sea.material = _shader(SEA)
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sea)

func _load_map():
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/map.json"))
	var verts = PackedVector2Array()
	var colors = PackedColorArray()
	var lines = PackedVector2Array()
	for p in data.provs:
		var color = Color(FIXED.get(p.s, PALETTE[abs(hash(p.s)) % PALETTE.size()]))
		color = color.darkened((abs(hash(p.n)) % 5) * 0.035)
		var rings = []
		var best = 0.0
		var center = Vector2.ZERO
		for flat in p.r:
			var ring = PackedVector2Array()
			for i in range(0, flat.size(), 2):
				ring.append(project(flat[i], flat[i + 1]))
			rings.append(ring)
			for i in Geometry2D.triangulate_polygon(ring):
				verts.append(ring[i])
				colors.append(color)
			var box = Rect2(ring[0], Vector2.ZERO)
			for v in ring:
				box = box.expand(v)
			if box.get_area() > best:
				best = box.get_area()
				center = box.get_center()
		var owner_name = TR.get(p.o, p.o)
		var outline = _points(p.e)
		lines.append_array(outline)
		provs.append({"name": p.n, "owner": owner_name, "rings": rings, "pos": center, "outline": outline, "factory": p.u})
		var c = countries.get_or_add(owner_name, {"sum": Vector2.ZERO, "area": 0.0, "count": 0, "factories": 0})
		c.sum += center * best
		c.area += best
		c.count += 1
		c.factories += int(p.u)
	for c in countries.values():
		c.pos = c.sum / max(c.area, 0.001)
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var glow = Node2D.new()
	var coast = _points(data.coast)
	glow.draw.connect(func():
		glow.draw_multiline(coast, Color(0.35, 0.65, 0.75, 0.12), 3.5)
		glow.draw_multiline(coast, Color(0.45, 0.75, 0.82, 0.25), 1.4))
	add_child(glow)
	var land = MeshInstance2D.new()
	land.material = _shader(LAND)
	if ResourceLoader.exists("res://art/kagit.png"):
		land.material.set_shader_parameter("paper", load("res://art/kagit.png"))
	land.mesh = mesh
	add_child(land)
	var borders = _points(data.borders)
	var edge = Node2D.new()
	edge.draw.connect(func():
		edge.draw_multiline(lines, Color(0, 0, 0, 0.4), -1.0)
		edge.draw_multiline(borders, Color(0.05, 0.04, 0.03, 0.9), 0.9)
		edge.draw_multiline(borders, Color("e8d29a"), 0.25)
		edge.draw_multiline(coast_line, Color(0.9, 0.86, 0.7, 0.7), -1.0))
	coast_line = _points(data.coast)
	add_child(edge)
	for c in data.cities:
		cities.append({"name": c.n, "pop": int(c.p), "capital": c.c, "factory": c.u, "pos": project(c.x, c.y)})

func _process(delta):
	clock += delta
	ripple_t += delta
	var before = int(day / 30)
	day += delta * speed * 3.0
	if player != "" and int(day / 30) > before:
		money += countries[player].count * 12
		iron += countries[player].factories * 8
	top.text = "  %d %s %d" % [int(day) % 30 + 1, MONTHS[int(day / 30) % 12], 1935 + int(day / 360)]
	if player != "":
		top.text += "   |   %s   Para %d   Demir %d" % [player, money, iron]
	var k = 1.0 - exp(-8.0 * delta)
	if touches.size() < 2:
		camera.zoom = camera.zoom.lerp(Vector2.ONE * target_zoom, k * 0.5)
	if touches.is_empty():
		if target != null:
			camera.position = camera.position.lerp(target, k * 0.7)
		else:
			camera.position += velocity * delta
			velocity *= exp(-4.0 * delta)
	camera.position = camera.position.clamp(Vector2(-1800, -1300), Vector2(1800, 900))
	overlay.queue_redraw()

func _text(pos: Vector2, text: String, size: int, color: Color, used: Array, center := false) -> bool:
	var z = camera.zoom.x
	var font = ThemeDB.fallback_font
	var dim = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var off = Vector2(-dim.x / 2.0, size * 0.35) if center else Vector2(9, size * 0.35)
	var box = Rect2((pos - camera.position) * z + off - Vector2(0, size), dim).grow(5)
	for other in used:
		if other.intersects(box):
			return false
	used.append(box)
	overlay.draw_set_transform(pos, 0.0, Vector2.ONE / z)
	overlay.draw_string_outline(font, off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.65 * color.a))
	overlay.draw_string(font, off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	overlay.draw_set_transform(Vector2.ZERO)
	return true

func _draw_overlay():
	var z = camera.zoom.x
	var half = get_viewport_rect().size / z / 2.0
	var view = Rect2(camera.position - half, half * 2.0)
	var used = []
	if selected:
		var glow = 0.5 + 0.5 * sin(clock * 4.0)
		overlay.draw_multiline(selected.outline, Color(1, 0.75, 0.3, 0.3), (7.0 + glow * 7.0) / z)
		overlay.draw_multiline(selected.outline, Color("ffe19a"), 2.5 / z)
	if ripple_t < 0.8:
		overlay.draw_arc(ripple, (10.0 + ripple_t * 90.0) / z, 0, TAU, 48, Color(1, 0.85, 0.5, 1.0 - ripple_t / 0.8), 3.0 / z, true)
	if z < 7.0:
		for n in countries:
			var c = countries[n]
			if view.has_point(c.pos) and c.area * z * z > 9000.0:
				_text(c.pos, n, 22, Color(0.97, 0.92, 0.78, clampf((7.0 - z) / 2.0, 0.0, 1.0)), used, true)
	var shown = 0
	for city in cities:
		if shown >= 45 or not view.has_point(city.pos):
			continue
		if (city.capital and z > 2.5) or (z > 5.0 and city.factory) or z > 9.0:
			if _text(city.pos, city.name, 15, Color("f4e9c9"), used):
				overlay.draw_circle(city.pos, (5.0 if city.capital else 3.0) / z, Color("ffd56b" if city.capital else "f4e9c9"))
				shown += 1
				if city.factory:
					var a = clock * 1.5
					for i in 3:
						overlay.draw_arc(city.pos, 9.0 / z, a + i * TAU / 3, a + i * TAU / 3 + 1.2, 8, Color("ffb347"), 2.0 / z, true)
func _build_ui():
	var layer = CanvasLayer.new()
	add_child(layer)
	var sky = ColorRect.new()
	sky.material = _shader(CLOUD)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade = ColorRect.new()
	shade.material = _shader(VIGNETTE)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("141a1ef2")
	style.border_color = Color("c9a85f")
	style.border_width_left = 5
	style.set_corner_radius_all(6)
	style.set_content_margin_all(18)
	style.shadow_size = 18
	style.shadow_color = Color(0, 0, 0, 0.5)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2(20, 20)
	panel.custom_minimum_size.x = 340
	layer.add_child(panel)
	var box = VBoxContainer.new()
	panel.add_child(box)
	title = Label.new()
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("f4e9c9"))
	box.add_child(title)
	info = Label.new()
	info.add_theme_font_size_override("font_size", 19)
	info.add_theme_color_override("font_color", Color("b9b4a3"))
	box.add_child(info)
	pick = Button.new()
	pick.text = "Bu ülkeyle oyna"
	pick.custom_minimum_size.y = 56
	pick.visible = false
	pick.pressed.connect(func():
		player = selected.owner
		speed = 1
		pick.visible = false)
	box.add_child(pick)
	var bar = HBoxContainer.new()
	layer.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for t in [["II", 0], [">", 1], [">>", 4]]:
		var btn = Button.new()
		btn.text = t[0]
		btn.custom_minimum_size = Vector2(70, 56)
		btn.pressed.connect(func(): speed = t[1])
		bar.add_child(btn)
	top = Label.new()
	top.add_theme_font_size_override("font_size", 24)
	top.add_theme_color_override("font_color", Color("f4e9c9"))
	bar.add_child(top)
	_show_panel("1 Ocak 1935", "Bir eyalete dokun")

func _show_panel(head: String, body: String):
	title.text = head
	info.text = body
	panel.reset_size()
	panel.position.x = -380
	create_tween().tween_property(panel, "position:x", 20.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _to_world(screen: Vector2) -> Vector2:
	return camera.position + (screen - get_viewport_rect().size / 2.0) / camera.zoom.x

func _unhandled_input(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			if touches.is_empty():
				moved = 0.0
				multi = false
			touches[event.index] = event.position
			multi = multi or touches.size() > 1
			velocity = Vector2.ZERO
			target = null
		else:
			touches.erase(event.index)
			if touches.is_empty() and not multi and moved < 20.0:
				velocity = Vector2.ZERO
				_select(event.position)
	elif event is InputEventScreenDrag and touches.has(event.index):
		moved += event.relative.length()
		if touches.size() == 1:
			camera.position -= event.relative / camera.zoom.x
			velocity = -event.velocity / camera.zoom.x
		elif touches.size() == 2:
			var keys = touches.keys()
			var other = touches[keys[1] if keys[0] == event.index else keys[0]]
			var old = touches[event.index]
			var anchor = _to_world((old + other) / 2.0)
			var factor = event.position.distance_to(other) / maxf(old.distance_to(other), 1.0)
			target_zoom = clampf(camera.zoom.x * factor, 1.2, 40.0)
			camera.zoom = Vector2.ONE * target_zoom
			camera.position += anchor - _to_world((event.position + other) / 2.0)
		touches[event.index] = event.position

func _select(screen: Vector2):
	var pos = _to_world(screen)
	selected = null
	for p in provs:
		for ring in p.rings:
			if Geometry2D.is_point_in_polygon(pos, ring):
				selected = p
	ripple = pos
	ripple_t = 0.0
	pick.visible = selected != null and player == ""
	if selected:
		target = selected.pos
		target_zoom = maxf(target_zoom, 9.0)
		_show_panel(selected.name, "%s\n%d eyalet, %d üretim merkezi%s" % [selected.owner, countries[selected.owner].count, countries[selected.owner].factories, "\nÜretim şehri" if selected.factory else ""])
	else:
		_show_panel("Açık deniz", "")
