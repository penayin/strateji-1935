extends Node2D
# Aşama 1: dünya haritası. Sürükle, iki parmakla yakınlaştır, dokunup seç.

const COLORS = [Color("8a7f5c"), Color("6f7d5a"), Color("9a7356"), Color("7d6b62"), Color("a08d5f"), Color("5f7468")]

var countries = []  # {name, rings, color}
var cities = []     # {name, country, pop, capital, pos}
var camera: Camera2D
var overlay: Node2D
var panel: PanelContainer
var label: Label
var touches = {}
var moved = 0.0
var multi = false
var selected_country = null
var selected_city = null

func _ready():
	_load_countries()
	_load_cities()
	var land = Node2D.new()
	land.draw.connect(_draw_land.bind(land))
	add_child(land)
	overlay = Node2D.new()
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	camera = Camera2D.new()
	camera.position = project(30, 42)  # Avrupa ve Türkiye
	camera.zoom = Vector2.ONE * 2.0
	add_child(camera)
	_build_ui()

# Miller projeksiyonu
func project(lon: float, lat: float) -> Vector2:
	var y = 1.25 * asinh(tan(0.4 * deg_to_rad(lat)))
	return Vector2(lon, -rad_to_deg(y)) * 10.0

func _features(path: String) -> Array:
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data["features"] if data else []

func _load_countries():
	for f in _features("res://data/countries.geojson"):
		var geo = f["geometry"]
		var polys = geo["coordinates"] if geo["type"] == "MultiPolygon" else [geo["coordinates"]]
		var rings = []
		for poly in polys:
			var ring = PackedVector2Array()
			for p in poly[0]:
				ring.append(project(p[0], p[1]))
			ring.remove_at(ring.size() - 1)
			if ring.size() >= 3:
				rings.append(ring)
		var props = f["properties"]
		var title = props.get("NAME_TR")
		if title == null:
			title = props.get("NAME", "?")
		countries.append({"name": title, "rings": rings, "color": COLORS[countries.size() % COLORS.size()]})

func _load_cities():
	for f in _features("res://data/cities.geojson"):
		var props = f["properties"]
		var c = f["geometry"]["coordinates"]
		cities.append({"name": props.get("name", "?"), "country": props.get("adm0name", ""),
			"pop": int(props.get("pop_max", 0)), "capital": props.get("featurecla", "") == "Admin-0 capital",
			"pos": project(c[0], c[1])})

func _draw_land(node: Node2D):
	for country in countries:
		for ring in country.rings:
			if not Geometry2D.triangulate_polygon(ring).is_empty():
				node.draw_colored_polygon(ring, country.color)
			var line = ring.duplicate()
			line.append(ring[0])
			node.draw_polyline(line, Color("2b2418"), -1.0)

func _visible_city(city) -> bool:
	var z = camera.zoom.x
	return z > 6.0 or (z > 3.0 and city.pop > 1000000) or (z > 1.2 and city.capital)

func _draw_overlay():
	var z = camera.zoom.x
	if selected_country:
		for ring in selected_country.rings:
			var line = ring.duplicate()
			line.append(ring[0])
			overlay.draw_polyline(line, Color("ffd56b"), 3.0 / z)
	var font = ThemeDB.fallback_font
	for city in cities:
		if not _visible_city(city):
			continue
		overlay.draw_circle(city.pos, (5.0 if city.capital else 3.5) / z, Color("f4e9c9"))
		overlay.draw_set_transform(city.pos, 0.0, Vector2.ONE / z)
		overlay.draw_string(font, Vector2(8, 5), city.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f4e9c9"))
		overlay.draw_set_transform(Vector2.ZERO)
	if selected_city:
		overlay.draw_arc(selected_city.pos, 12.0 / z, 0, TAU, 32, Color("ffd56b"), 2.5 / z)

func _build_ui():
	var layer = CanvasLayer.new()
	add_child(layer)
	panel = PanelContainer.new()
	panel.position = Vector2(20, 20)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("1d241cee")
	style.border_color = Color("b89a5a")
	style.set_border_width_all(2)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	label = Label.new()
	label.text = "1935 · Bir ülkeye veya şehre dokun"
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color("f4e9c9"))
	panel.add_child(label)

func _unhandled_input(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			if touches.is_empty():
				moved = 0.0
				multi = false
			touches[event.index] = event.position
			if touches.size() > 1:
				multi = true
		else:
			touches.erase(event.index)
			if touches.is_empty() and not multi and moved < 20.0:
				_select(event.position)
	elif event is InputEventScreenDrag and touches.has(event.index):
		moved += event.relative.length()
		if touches.size() == 1:
			camera.position -= event.relative / camera.zoom.x
		elif touches.size() == 2:
			var keys = touches.keys()
			var other = touches[keys[1] if keys[0] == event.index else keys[0]]
			var old = touches[event.index]
			var old_mid = (old + other) / 2.0
			var new_mid = (event.position + other) / 2.0
			var anchor = _to_world(old_mid)
			var factor = event.position.distance_to(other) / max(old.distance_to(other), 1.0)
			camera.zoom = Vector2.ONE * clamp(camera.zoom.x * factor, 0.4, 20.0)
			camera.position += anchor - _to_world(new_mid)
			overlay.queue_redraw()
		touches[event.index] = event.position

func _to_world(screen: Vector2) -> Vector2:
	return camera.position + (screen - get_viewport_rect().size / 2.0) / camera.zoom.x

func _select(screen: Vector2):
	var pos = _to_world(screen)
	selected_city = null
	selected_country = null
	for city in cities:
		if _visible_city(city) and city.pos.distance_to(pos) * camera.zoom.x < 28.0:
			selected_city = city
			break
	if selected_city:
		label.text = "%s\n%s\nNüfus (bugünkü): %d" % [selected_city.name, selected_city.country, selected_city.pop]
	else:
		for country in countries:
			for ring in country.rings:
				if Geometry2D.is_point_in_polygon(pos, ring):
					selected_country = country
		label.text = selected_country.name if selected_country else "Açık deniz"
	overlay.queue_redraw()
	panel.reset_size()
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.25)
	overlay.modulate = Color(1.6, 1.6, 1.6)
	create_tween().tween_property(overlay, "modulate", Color.WHITE, 0.5)
