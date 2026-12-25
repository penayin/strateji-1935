extends Node2D
# Harita 3: modern görünüm, akıcı kamera, canlı deniz.

const PALETTE = ["4a5568", "6b5a3a", "3f5541", "6e3b34", "5a4a5e", "7a6236", "36545a", "55504a"]
const FIXED = {"Turkey": "8e2a24", "Germany": "3d3f42", "United Kingdom": "7d2b2e", "France": "34508a", "Italy": "4c6b34", "USSR": "6f2320", "Soviet Union": "6f2320", "United States": "4d5761", "Japan": "8a7a62", "China": "97763a"}
const TR = {"Iceland": "İzlanda", "Morocco": "Fas", "Rio De Oro": "Rio de Oro", "Ghana": "Altın Sahili", "French Equatorial Africa": "Fransız Ekvator Afrikası", "Zaire (Belgium)": "Belçika Kongosu", "Kenya": "Kenya", "Syria (France)": "Suriye (Fransız)", "Mandatory Palestine (GB)": "Filistin (İngiliz)", "Lithuania": "Litvanya", "Estonia": "Estonya", "Latvia": "Letonya", "Yemen": "Yemen", "Hail": "Hail", "Emirate of Bin Shal'an": "Bin Şalan Emirliği", "Angola": "Angola", "Zambia": "Kuzey Rodezya", "Sudan": "Sudan", "Norway": "Norveç", "Sweden": "İsveç", "Finland": "Finlandiya", "Denmark": "Danimarka", "Netherlands": "Hollanda", "Belgium": "Belçika", "Switzerland": "İsviçre", "Austria": "Avusturya", "Hungary": "Macaristan", "Czechoslovakia": "Çekoslovakya", "Yugoslavia": "Yugoslavya", "Albania": "Arnavutluk", "Portugal": "Portekiz", "Ireland": "İrlanda", "Iran": "İran", "Mesopotamia (GB)": "Irak (İngiliz)", "Algeria": "Cezayir", "Libya (IT)": "Libya (İtalyan)", "French West Africa": "Fransız Batı Afrikası", "Nigeria": "Nijerya", "Ethiopia": "Habeşistan", "British Raj": "Hindistan (İngiliz)", "Tibet": "Tibet", "Mongolia": "Moğolistan", "White Russia": "Beyaz Rusya", "Tanzania, United Republic of": "Tanganika", "Mozambique": "Mozambik", "Union of South Africa": "Güney Afrika", "Canada": "Kanada", "Mexico": "Meksika", "Brazil": "Brezilya", "Argentina": "Arjantin", "Australia": "Avustralya", "Afghanistan": "Afganistan", "Ukraine": "Ukrayna", "Soviet Union": "Sovyetler Birliği", "Turkey": "Türkiye", "Germany": "Almanya", "United Kingdom": "Birleşik Krallık", "France": "Fransa", "Italy": "İtalya", "USSR": "Sovyetler Birliği", "United States": "ABD", "Japan": "Japonya", "China": "Çin", "Spain": "İspanya", "Greece": "Yunanistan", "Bulgaria": "Bulgaristan", "Poland": "Polonya", "Persia": "İran", "Iraq": "Irak", "Egypt": "Mısır", "Romania": "Romanya"}
const INFO = {"Turkey": ["Mustafa Kemal Atatürk", "Ankara", "Cumhuriyet"], "Germany": ["Adolf Hitler", "Berlin", "Tek parti diktatörlüğü"], "USSR": ["Josef Stalin", "Moskova", "Sosyalist tek parti"], "United Kingdom": ["Başbakan Ramsay MacDonald", "Londra", "Parlamenter monarşi"], "France": ["Başbakan P.-É. Flandin", "Paris", "Cumhuriyet"], "Italy": ["Benito Mussolini", "Roma", "Faşist diktatörlük"], "United States": ["Franklin D. Roosevelt", "Washington", "Başkanlık cumhuriyeti"], "Japan": ["Başbakan Keisuke Okada", "Tokyo", "İmparatorluk"], "Poland": ["Józef Piłsudski", "Varşova", "Otoriter cumhuriyet"]}
const LAND = """shader_type canvas_item;
varying vec2 w;
uniform sampler2D relief : filter_linear;
uniform sampler2D shore : filter_linear, hint_default_white;
uniform float has = 0.0;
uniform float zoom = 2.5;
float h(vec2 p){ return fract(sin(dot(p, vec2(41.3,289.1)))*43758.5); }
float n(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x), mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x), f.y); }
void vertex(){ w = VERTEX; }
void fragment(){
	float lat = atan(sinh(radians(-w.y/10.0)/1.25))/0.8;
	vec2 uv = vec2((w.x/10.0+180.0)/360.0, 0.5 - lat/PI);
	float grain = n(w*0.25)*0.5 + n(w*1.1)*0.3 + n(w*4.0)*0.2;
	float shade = mix(1.0, 1.0 + (texture(relief, uv).r - 0.5)*2.4, has);
	float slope = texture(relief, uv).r - texture(relief, uv + vec2(0.0005, 0.0009)).r;
	float patch_tone = n(w*0.07)*0.65 + n(w*0.31)*0.35;
	vec3 ground = mix(vec3(0.20,0.27,0.14), vec3(0.47,0.37,0.21), patch_tone);
	COLOR.rgb = mix(COLOR.rgb, ground, 0.22);
	float fine = (n(w*9.0) - 0.5) * 0.22 * smoothstep(5.0, 14.0, zoom);
	COLOR.rgb *= shade * (0.82 + grain*0.36 + fine) + slope*2.6*has;
	float beach = smoothstep(0.80, 0.50, texture(shore, uv).r);
	COLOR.rgb = mix(COLOR.rgb, vec3(0.66, 0.57, 0.38), beach*0.5);
	float gray = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR.rgb = mix(vec3(gray), COLOR.rgb, 1.3) * 1.08;
}"""
const SKY = """shader_type canvas_item;
uniform vec2 center;
uniform vec2 screen = vec2(1280.0, 800.0);
uniform float zoom = 2.5;
float h(vec2 p){ return fract(sin(dot(p, vec2(41.3,289.1)))*43758.5); }
float n(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x), mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x), f.y); }
float fbm(vec2 p){ return n(p)*0.55 + n(p*2.3)*0.27 + n(p*5.1)*0.12 + n(p*11.0)*0.06; }
void fragment(){
	vec2 p = (center + (UV - 0.5)*screen/zoom) * vec2(0.010, 0.016) + vec2(TIME*0.05, TIME*0.008);
	float far = 1.0 - smoothstep(3.0, 6.5, zoom);
	float cloud = smoothstep(0.54, 0.80, fbm(p)) * far * 0.65;
	float shade = smoothstep(0.54, 0.80, fbm(p - vec2(0.09, 0.14))) * far * 0.28;
	float edge = smoothstep(0.35, 0.8, distance(UV, vec2(0.5))) * 0.45;
	float dark = max(shade*(1.0 - cloud), edge);
	float alpha = cloud + dark*(1.0 - cloud);
	COLOR = vec4(vec3(0.86, 0.89, 0.92)*cloud/max(alpha, 0.001), alpha);
}"""
const MONTHS = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
const SEA = """shader_type canvas_item;
varying vec2 w;
uniform sampler2D shore : filter_linear, hint_default_black;
uniform float zoom = 2.5;
float h(vec2 p){ return fract(sin(dot(p, vec2(41.3,289.1)))*43758.5); }
float n(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x), mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x), f.y); }
void vertex(){ w = VERTEX; }
void fragment(){
	float lat = atan(sinh(radians(-w.y/10.0)/1.25))/0.8;
	vec2 uv = vec2((w.x/10.0+180.0)/360.0, 0.5 - lat/PI);
	float shallow = texture(shore, uv).r;
	float deep = n(w*0.02) * 0.6 + n(w*0.09) * 0.4;
	vec3 col = mix(vec3(0.018,0.055,0.105), vec3(0.035,0.095,0.16), deep);
	col = mix(col, vec3(0.07,0.24,0.29), smoothstep(0.02, 0.55, shallow));
	float close = smoothstep(3.0, 7.0, zoom);
	if (close > 0.0) {
		float a = n(w*0.9 + vec2(TIME*0.9, TIME*0.5));
		float b = n(w*1.7 - vec2(TIME*0.8, -TIME*0.7));
		float ripple = 1.0 - abs(a - b);
		col += vec3(0.10,0.17,0.20) * pow(ripple, 6.0) * close * 0.55;
		float swell = sin(dot(w, vec2(1.6, 2.6)) - TIME*2.6 + n(w*0.35 + TIME*0.15)*7.0);
		col += vec3(0.02,0.07,0.09) * swell * close;
		col += vec3(0.20,0.28,0.32) * smoothstep(0.82, 1.0, swell) * smoothstep(0.45, 0.8, b) * close;
		float foam = smoothstep(0.75, 1.0, sin(shallow*38.0 - TIME*1.6 + a*3.0)) * smoothstep(0.18, 0.5, shallow);
		col += vec3(0.30,0.40,0.42) * foam * close;
	}
	COLOR = vec4(col, 1.0);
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
var buildings = []
var coast_set = {}
var sky_material: ShaderMaterial
var last_drag = 0
const ROUTES = [[-4, 36, 0, 37, 5, 38, 10, 38.3, 13, 35.5, 19, 35, 28, 33.5], [29.8, 42, 34, 43.2, 38.5, 42.5], [-10, 44, -30, 42, -55, 40], [3, 54, 3.5, 57, 2, 60]]
var sea_material: ShaderMaterial
var land_material: ShaderMaterial
const LABEL_AT = {"ABD": Vector2(-99, 39), "Sovyetler Birliği": Vector2(75, 60), "Kanada": Vector2(-105, 57), "Fransa": Vector2(2.3, 46.8), "Birleşik Krallık": Vector2(-1.8, 53)}
var highlight: MeshInstance2D
var ring_node: Node2D
var ring_zoom = 0.0
var order = []
var port_button: Button
var factory_button: Button
var outlines = {}
var picked = ""
var serif: Font
var flag: TextureRect
var face: TextureRect

func project(lon, lat) -> Vector2:
	return Vector2(lon, -rad_to_deg(1.25 * asinh(tan(0.8 * deg_to_rad(lat))))) * 10.0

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
	serif = ThemeDB.fallback_font
	if ResourceLoader.exists("res://art/yazi.ttf"):
		serif = load("res://art/yazi.ttf")
	var sea = ColorRect.new()
	sea.position = Vector2(-3000, -2500)
	sea.size = Vector2(6000, 4500)
	sea_material = shader(SEA)
	if ResourceLoader.exists("res://art/kiyi.png"):
		sea_material.set_shader_parameter("shore", load("res://art/kiyi.png"))
	sea.material = sea_material
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sea)
	camera = Camera2D.new()
	camera.position = project(33, 40)
	camera.zoom = Vector2.ONE * 2.5
	add_child(camera)
	load_map()
	order = countries.keys()
	order.sort_custom(func(x, y): return countries[x].area > countries[y].area)
	highlight = MeshInstance2D.new()
	add_child(highlight)
	ring_node = Node2D.new()
	ring_node.draw.connect(draw_ring)
	add_child(ring_node)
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
			var parts = [ring]
			if Geometry2D.triangulate_polygon(ring).is_empty():
				parts = Geometry2D.offset_polygon(ring, 0.03)
			for part in parts:
				for i in Geometry2D.triangulate_polygon(part):
					tris.append(part[i])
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
		provs.append({"name": p.n, "key": p.o, "land": land_name, "tris": tris, "box": box, "pos": center, "outline": outline, "factory": p.u})
		var c = countries.get_or_add(land_name, {"key": p.o, "sum": Vector2.ZERO, "area": 0.0, "regions": 0, "factories": 0, "pos": Vector2.ZERO})
		c.sum += center * best
		c.area += best
		c.regions += 1
		c.factories += int(p.u)
	for c in countries.values():
		c.pos = c.sum / maxf(c.area, 0.001)
	for key in LABEL_AT:
		if countries.has(key):
			countries[key].pos = project(LABEL_AT[key].x, LABEL_AT[key].y)
	for c in data.cities:
		cities.append({"name": c.n, "capital": c.c, "factory": c.u, "pos": project(c.x, c.y)})
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for key in data.outlines:
		outlines[TR.get(key, key)] = points(data.outlines[key])
	var coast = points(data.coast)
	var borders = points(data.borders)
	for v in coast:
		coast_set[v] = true
	var land = MeshInstance2D.new()
	land.mesh = mesh
	land_material = shader(LAND)
	land.material = land_material
	if ResourceLoader.exists("res://art/kabartma.jpg"):
		land.material.set_shader_parameter("relief", load("res://art/kabartma.jpg"))
		land.material.set_shader_parameter("has", 1.0)
	if ResourceLoader.exists("res://art/kiyi.png"):
		land_material.set_shader_parameter("shore", load("res://art/kiyi.png"))
	add_child(land)
	var edge = Node2D.new()
	edge.draw.connect(func():
		edge.draw_multiline(lines, Color(0, 0, 0, 0.28), -1.0)
		edge.draw_multiline(borders, Color(0.02, 0.04, 0.07, 0.95), 0.8)
		edge.draw_multiline(borders, Color(0.86, 0.74, 0.5, 0.75), 0.25)
		edge.draw_multiline(coast, Color(0.55, 0.75, 0.85, 0.7), -1.0))
	add_child(edge)

func label(pos, text, size, color, used, center) -> bool:
	var z = camera.zoom.x
	var font = serif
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
	if z < 6.0:
		for n in order:
			var c = countries[n]
			if view.has_point(c.pos) and c.area * z * z > 2500.0:
				var size = int(clampf(sqrt(c.area) * z * 0.09, 13.0, 32.0) / 4.0) * 4
				label(c.pos, n.replace("i", "İ").to_upper(), size, Color(0.94, 0.88, 0.74, clampf(6.0 - z, 0.0, 0.95)), used, true)
	for item in buildings:
		if view.has_point(item.pos):
			var grow = clampf((clock - item.born) / 3.0, 0.15, 1.0)
			if item.port:
				draw_port(item.pos, grow, z)
			else:
				draw_factory(item.pos, grow, z)
	draw_ships(z, view)
	var towns = 0
	var count = 0
	for city in cities:
		if count >= 40 or not view.has_point(city.pos):
			continue
		if (city.capital and z > 3.0) or (city.factory and z > 6.0) or z > 10.0:
			if label(city.pos, city.name, 16, Color("f2f5f8"), used, false):
				count += 1
				if z > (8.0 if city.capital else 11.0) and towns < 9:
					towns += 1
					draw_town(city.pos, city.name, city.capital)
				overlay.draw_circle(city.pos, 5.0 / z, Color("ffcf5c") if city.capital else Color("ffffff"))
				if city.factory:
					var wave = fmod(clock * 0.7, 1.0)
					overlay.draw_arc(city.pos, (6.0 + wave * 12.0) / z, 0, TAU, 24, Color(1.0, 0.7, 0.25, 1.0 - wave), 2.0 / z, true)

func draw_ring():
	var z = camera.zoom.x
	if picked != "" and outlines.has(picked):
		ring_node.draw_multiline(outlines[picked], Color("fff3da"), 2.5 / z)
	if selected != null:
		ring_node.draw_multiline(selected.outline, Color("ffc85a"), 2.0 / z)

func mark():
	ring_node.queue_redraw()
	highlight.mesh = null
	if selected == null or selected.tris.is_empty():
		return
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = selected.tris
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	highlight.mesh = mesh

func face4(a, b, c, d, color):
	overlay.draw_primitive(PackedVector2Array([a, b, c, d]), PackedColorArray([color]), PackedVector2Array())

func block(x, y, w, h, color):
	var d = Vector2(4, -3)
	var a = Vector2(x, y)
	var b = Vector2(x + w, y)
	var up = Vector2(0, -h)
	face4(a + Vector2(2, 2), b + Vector2(7, 2), b + Vector2(9, -2), a + Vector2(6, -2), Color(0, 0, 0, 0.3))
	face4(a, b, b + up, a + up, color)
	face4(b, b + d, b + d + up, b + up, color.darkened(0.35))
	face4(a + up, b + up, b + up + d, a + up + d, color.lightened(0.25))
	if h > 6 and w >= 6:
		for i in int(w / 3):
			overlay.draw_rect(Rect2(x + 1 + i * 3, y - h + 2, 1.4, 2), Color("ffe29a"))
			overlay.draw_rect(Rect2(x + 1 + i * 3, y - 4, 1.4, 2), Color("2c3440"))

func house(x, y, w, h, wall, roof):
	var d = Vector2(4, -3)
	block(x, y, w, h, wall)
	var left = Vector2(x - 1, y - h)
	var right = Vector2(x + w + 1, y - h)
	var top = Vector2(x + w / 2.0, y - h - 5)
	face4(left, top, top + d, left + d, roof.lightened(0.15))
	face4(top, right, right + d, top + d, roof.darkened(0.25))
	face4(left, top, right, right, roof)

func tree(x, y):
	var sway = sin(clock * 2.0 + x) * 0.6
	overlay.draw_rect(Rect2(x, y - 3, 1, 3), Color("4a3524"))
	overlay.draw_circle(Vector2(x + 0.5 + sway, y - 5), 2.8, Color("2f6a34"))
	overlay.draw_circle(Vector2(x - 0.3 + sway, y - 6), 1.6, Color("5f9a4c"))

func smoke(x, y, phase):
	for k in 3:
		var t = fmod(clock * 0.35 + k / 3.0 + phase, 1.0)
		overlay.draw_circle(Vector2(x + t * 7, y - t * 12), 1.0 + t * 2.8, Color(0.85, 0.85, 0.87, (1.0 - t) * 0.5))

func traffic(a, b, speed, color, size):
	for k in 3:
		var t = fmod(clock * speed + k / 3.0, 1.0)
		overlay.draw_rect(Rect2(a.lerp(b, t) - size / 2.0, size), color)

func draw_town(pos, key, capital):
	overlay.draw_set_transform(pos + Vector2(0, -0.4), 0.0, Vector2.ONE * (0.085 if capital else 0.065))
	var r = absi(hash(key))
	face4(Vector2(-42, -6), Vector2(0, -36), Vector2(42, -6), Vector2(0, 24), Color(0.58, 0.51, 0.37, 0.9))
	overlay.draw_line(Vector2(-36, -9), Vector2(32, 9), Color("3d3a36"), 3.0)
	overlay.draw_line(Vector2(-26, 9), Vector2(26, -22), Color("3d3a36"), 3.0)
	var walls = [Color("e2cfa4"), Color("c4906c"), Color("d3ccbd")]
	var roofs = [Color("ad4330"), Color("85503a"), Color("52606f")]
	var spots = [Vector2(-10, -22), Vector2(5, -21), Vector2(-26, -10), Vector2(19, -11)]
	for i in spots.size():
		house(spots[i].x, spots[i].y, 8, 6 + (r >> i) % 5, walls[(r + i) % 3], roofs[(r >> 2) % 3])
	smoke(-7, -34, 0.0)
	if capital:
		block(-13, -4, 5, 17, Color("e9dfc6"))
		block(-8, -4, 17, 11, Color("f0e6cc"))
		block(9, -4, 5, 17, Color("e9dfc6"))
		overlay.draw_circle(Vector2(2, -17), 7.0, Color("4f9a8c"))
		overlay.draw_circle(Vector2(0, -19), 2.5, Color("8fd0bf"))
		for x in [-10.0, 2.0, 12.0]:
			var top = -36.0 if x == 2.0 else -31.0
			var flutter = sin(clock * 5.0 + x) * 1.5
			overlay.draw_line(Vector2(x, -22), Vector2(x, top), Color("f2ead6"), 1.0)
			face4(Vector2(x, top), Vector2(x + 9, top + 1 + flutter), Vector2(x + 9, top + 6 + flutter), Vector2(x, top + 5), Color("d13a2f"))
	else:
		block(-5, -5, 11, 10, Color("e3d7bb"))
		house(-2, -15, 5, 8, Color("e2cfa4"), Color("ad4330"))
	for i in 3:
		house(-24 + i * 16, 5 + (i % 2) * 6, 8, 5 + (r >> (i + 4)) % 4, walls[i], roofs[(r + i) % 3])
	smoke(22, -22, 0.4)
	tree(-33, -2)
	tree(31, -1)
	tree(-4, 18)
	tree(13, -1)
	tree(-15, 10)
	traffic(Vector2(-36, -9), Vector2(32, 9), 0.11, Color("1d2229"), Vector2(4, 2.5))
	traffic(Vector2(26, -22), Vector2(-26, 9), 0.07, Color("f4e3c0"), Vector2(1.5, 2.5))
	if capital:
		var angle = clock * 0.6 + r % 7
		var at = Vector2(cos(angle) * 40, sin(angle) * 17 - 38)
		var nose = Vector2(-sin(angle) * 40, cos(angle) * 17).normalized()
		var wing = nose.orthogonal()
		overlay.draw_line(at + Vector2(8, 30) - nose * 4, at + Vector2(8, 30) + nose * 4, Color(0, 0, 0, 0.25), 2.0)
		overlay.draw_line(at - nose * 6, at + nose * 6, Color("d8dde2"), 2.5)
		overlay.draw_line(at - wing * 8, at + wing * 8, Color("b9c0c8"), 2.0)
	overlay.draw_set_transform(Vector2.ZERO)

func draw_ships(z, view):
	if z < 2.0:
		return
	for i in ROUTES.size():
		var path = points(ROUTES[i])
		var legs = path.size() - 1
		var t = pingpong(clock * 0.06 + i * 1.7, float(legs))
		var leg = mini(int(t), legs - 1)
		var at = path[leg].lerp(path[leg + 1], t - leg)
		if not view.has_point(at):
			continue
		var forward = 1.0 if fmod(clock * 0.06 + i * 1.7, legs * 2.0) < legs else -1.0
		var dir = (path[leg + 1] - path[leg]).normalized() * forward
		overlay.draw_set_transform(at, dir.angle(), Vector2.ONE * clampf(2.5 / z, 0.12, 0.9))
		for k in 4:
			overlay.draw_circle(Vector2(-10 - k * 6, sin(clock * 4.0 + k)), 2.0 + k, Color(0.85, 0.95, 1.0, 0.3 - k * 0.06))
		face4(Vector2(-9, -3), Vector2(5, -3), Vector2(5, 3), Vector2(-9, 3), Color("7d8794"))
		face4(Vector2(5, -3), Vector2(11, 0), Vector2(11, 0.1), Vector2(5, 3), Color("7d8794"))
		overlay.draw_rect(Rect2(-4, -1.5, 6, 3), Color("e6e1d3"))
		overlay.draw_set_transform(Vector2.ZERO)

func draw_factory(pos, grow, z):
	overlay.draw_set_transform(pos, 0.0, Vector2.ONE * maxf(0.09, 1.2 / z))
	house(-14, 0, 22, 10 * grow, Color("9a5b45"), Color("4d5866"))
	block(12, 0, 9, 7 * grow, Color("8d8578"))
	for i in 2:
		var x = -10 + i * 9
		block(x, -10 * grow, 4, 12 * grow, Color("6e625c"))
		for k in 3:
			var t = fmod(clock * 0.4 + k / 3.0 + i * 0.2, 1.0)
			overlay.draw_circle(Vector2(x + 3 + t * 10, -23 * grow - t * 16), 2.0 + t * 4.0, Color(0.8, 0.8, 0.8, (1.0 - t) * 0.5 * grow))
	overlay.draw_set_transform(Vector2.ZERO)

func draw_port(pos, grow, z):
	overlay.draw_set_transform(pos, 0.0, Vector2.ONE * maxf(0.09, 1.2 / z))
	block(-18, 4, 36, 3, Color("8a6b45"))
	house(-14, 0, 13, 9 * grow, Color("a7553f"), Color("4d5866"))
	tree(-20, 2)
	block(5, 1, 3, 20 * grow, Color("d0a23c"))
	overlay.draw_line(Vector2(6, 1 - 20 * grow), Vector2(22, 1 - 20 * grow), Color("d0a23c"), 2.0)
	overlay.draw_line(Vector2(20, 1 - 20 * grow), Vector2(20, -8), Color("eeeeee"), 1.0)
	var bob = sin(clock * 2.0) * 1.5
	face4(Vector2(12, 8 + bob), Vector2(34, 8 + bob), Vector2(30, 14 + bob), Vector2(16, 14 + bob), Color("4a5360"))
	block(20, 8 + bob, 7, 5, Color("d9d4c7"))
	overlay.draw_set_transform(Vector2.ZERO)

func coast_point(p):
	var found = []
	for v in p.outline:
		if coast_set.has(v):
			found.append(v)
	return null if found.is_empty() else found[found.size() / 2]

func has_building(region, port) -> bool:
	for item in buildings:
		if item.name == region and item.port == port:
			return true
	return false

func build(port):
	var cost = 400 if port else 300
	if selected == null or selected.land != player or money < cost or has_building(selected.name, port):
		return
	var at = coast_point(selected) if port else selected.pos
	if at == null:
		return
	money -= cost
	buildings.append({"name": selected.name, "port": port, "pos": at, "born": clock})
	goal = at
	goal_zoom = 18.0
	show_sheet()

func box_style(radius) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.07, 0.065, 0.06, 0.95)
	s.border_color = Color(0.72, 0.58, 0.32, 0.9)
	s.set_border_width_all(2)
	s.set_corner_radius_all(int(radius / 4.0))
	s.set_content_margin_all(18)
	s.shadow_size = 20
	s.shadow_color = Color(0, 0, 0, 0.45)
	return s

func text_label(size, color) -> Label:
	var l = Label.new()
	l.add_theme_font_override("font", serif)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(color))
	return l

func button(text) -> Button:
	var b = Button.new()
	b.text = text
	b.add_theme_font_override("font", serif)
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
	var sky = ColorRect.new()
	sky_material = shader(SKY)
	sky.material = sky_material
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", box_style(22))
	bar.position = Vector2(20, 16)
	layer.add_child(bar)
	status = text_label(22, "f2e7c9")
	bar.add_child(status)
	controls = HBoxContainer.new()
	controls.add_theme_constant_override("separation", 10)
	layer.add_child(controls)
	for item in [["II", 0], ["1x", 1], ["4x", 4]]:
		var b = button(item[0])
		b.pressed.connect(func(): speed = item[1])
		controls.add_child(b)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	sheet = PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", box_style(24))
	sheet.custom_minimum_size.x = 320
	sheet.visible = false
	layer.add_child(sheet)
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	sheet.add_child(column)
	var pictures = HBoxContainer.new()
	column.add_child(pictures)
	flag = picture(Vector2(120, 76))
	pictures.add_child(flag)
	face = picture(Vector2(110, 130))
	pictures.add_child(face)
	title = text_label(30, "ffffff")
	column.add_child(title)
	info = text_label(20, "a9b8c8")
	column.add_child(info)
	port_button = button("Liman kur (400)")
	port_button.pressed.connect(func(): build(true))
	column.add_child(port_button)
	factory_button = button("Fabrika kur (300)")
	factory_button.pressed.connect(func(): build(false))
	column.add_child(factory_button)
	var close = button("Kapat")
	close.pressed.connect(func():
		sheet.visible = false
		pick.visible = false
		selected = null
		picked = ""
		mark())
	column.add_child(close)
	pick = button("SEÇİMİ ONAYLA")
	pick.custom_minimum_size = Vector2(300, 68)
	pick.visible = false
	pick.pressed.connect(func():
		player = picked
		speed = 1
		pick.visible = false)
	layer.add_child(pick)

func picture(size) -> TextureRect:
	var t = TextureRect.new()
	t.custom_minimum_size = size
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	return t

func set_picture(node, path):
	node.visible = ResourceLoader.exists(path)
	if node.visible:
		node.texture = load(path)

func show_sheet():
	var c = countries[picked]
	set_picture(flag, "res://art/bayrak/%s.png" % c.key)
	set_picture(face, "res://art/lider/%s.png" % c.key)
	title.text = picked
	var text = ""
	if INFO.has(c.key):
		text = "Lider: %s\nBaşkent: %s\nYönetim: %s\n" % INFO[c.key]
	text += "%d eyalet · %d üretim merkezi" % [c.regions, c.factories]
	if selected != null:
		text += "\n\nSeçili eyalet: %s%s" % [selected.name, " (üretim)" if selected.factory else ""]
	info.text = text
	var mine = selected != null and picked == player
	port_button.visible = mine and coast_point(selected) != null and not has_building(selected.name, true)
	factory_button.visible = mine and not has_building(selected.name, false)
	mark()
	var fresh = not sheet.visible
	sheet.visible = true
	sheet.reset_size()
	var screen = get_viewport_rect().size
	pick.visible = player == ""
	pick.position = screen - Vector2(330, 90)
	if fresh:
		sheet.position = Vector2(-340, 96)
		create_tween().tween_property(sheet, "position:x", 16.0, 0.4).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)

func _process(delta):
	clock += delta
	var month = int(day / 30)
	day += delta * speed * 3.0
	if player != "" and int(day / 30) > month:
		money += countries[player].regions * 12
		iron += countries[player].factories * 8
		for item in buildings:
			if item.port:
				money += 40
			else:
				iron += 8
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
			velocity *= exp(-8.0 * delta)
	camera.position = camera.position.clamp(Vector2(-1800, -1300), Vector2(1800, 900))
	sea_material.set_shader_parameter("zoom", camera.zoom.x)
	if land_material != null:
		land_material.set_shader_parameter("zoom", camera.zoom.x)
	sky_material.set_shader_parameter("center", camera.position)
	sky_material.set_shader_parameter("zoom", camera.zoom.x)
	sky_material.set_shader_parameter("screen", get_viewport_rect().size)
	overlay.queue_redraw()
	var wave = sin(clock * 3.0)
	highlight.modulate = Color(1.0, 0.85, 0.45, 0.25 + wave * 0.1)
	ring_node.modulate.a = 0.8 + wave * 0.2
	if touches.is_empty() and absf(camera.zoom.x - ring_zoom) > ring_zoom * 0.15:
		ring_zoom = camera.zoom.x
		ring_node.queue_redraw()

func to_world(screen) -> Vector2:
	return camera.position + (screen - get_viewport_rect().size / 2.0) / camera.zoom.x

func on_ui(at) -> bool:
	for c in [bar, controls, sheet, pick]:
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
		if not event.pressed and (moved < 45.0 or Time.get_ticks_msec() - last_drag > 90):
			velocity = Vector2.ZERO
	elif event is InputEventScreenDrag and touches.has(event.index):
		last_drag = Time.get_ticks_msec()
		moved += event.relative.length()
		if touches.size() == 1 and moved > 12.0:
			camera.position -= event.relative / camera.zoom.x
			velocity = velocity.lerp(-event.velocity * 0.2 / camera.zoom.x, 0.5).limit_length(500.0 / camera.zoom.x)
		elif touches.size() == 2:
			var keys = touches.keys()
			var other = touches[keys[1] if keys[0] == event.index else keys[0]]
			var last = touches[event.index]
			var anchor = to_world((last + other) / 2.0)
			var factor = event.position.distance_to(other) / maxf(last.distance_to(other), 1.0)
			factor = pow(factor, 0.85)
			goal_zoom = clampf(camera.zoom.x * factor, 1.2, 40.0)
			camera.zoom = Vector2.ONE * goal_zoom
			camera.position += anchor - to_world((event.position + other) / 2.0)
		touches[event.index] = event.position

func select(screen):
	var pos = get_canvas_transform().affine_inverse() * screen
	var hit = null
	for p in provs:
		if not p.box.has_point(pos):
			continue
		for i in range(0, p.tris.size(), 3):
			if Geometry2D.point_is_inside_triangle(pos, p.tris[i], p.tris[i + 1], p.tris[i + 2]):
				hit = p
				break
		if hit != null:
			break
	if hit == null:
		sheet.visible = false
		pick.visible = false
		selected = null
		picked = ""
		mark()
		return
	selected = hit if picked == hit.land or camera.zoom.x >= 5.0 else null
	picked = hit.land
	show_sheet()
