class_name Hud
extends CanvasLayer
## Title screen, place names, speech bubbles, map and touch controls.

const INK := Color("#2a1420")
const CREAM := Color("#fff4dc")
const RED := Color("#b3182c")
const GOLD := Color("#ffcf6b")

var touch := false
var touch_move := Vector2.ZERO
var title: Control
var _font: FontVariation
var _hud: Control
var _name: Label
var _note: Label
var _ban_t := 0.0
var _prompt: Label
var _prompt_box: PanelContainer
var _clock: Label
var _help: Control
var _map: Control
var _map_tex: TextureRect
var _map_marks: Control
var _bubbles: Array = []
var _woofs: Array = []
var _paws: MultiMesh
var _paw_n := 0
var _pads: Control
var _stick_id := -1
var _stick_at := Vector2.ZERO
var _cam_id := -1
var _btns := {}
var _place := ""


func _ready() -> void:
	_font = FontVariation.new()
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.7
	touch = DisplayServer.is_touchscreen_available() and (OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile"))
	_hud = _full(self)
	_build_banner()
	_build_prompt()
	_clock = _label(_hud, "", 18, CREAM)
	_clock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_clock.offset_left = -220
	_clock.offset_right = -18
	_clock.offset_top = 12
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in 5:
		_bubbles.append(_make_bubble())
	_build_help()
	_build_map()
	if touch:
		_build_touch()
	_hud.visible = false
	_build_title()


func _full(p: Node) -> Control:
	var c := Control.new()
	p.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _label(p: Node, t: String, size: int, col: Color, outline := 6) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.16, 0.75))
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return l


func _style(bg: Color, border: Color, rad := 14, w := 3, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_corner_radius_all(rad)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.5
	s.content_margin_bottom = pad * 0.5
	return s


func blocking() -> bool:
	return title != null or _map.visible


# ------------------------------------------------------------ title
func _build_title() -> void:
	title = _full(self)
	var shade := TextureRect.new()
	var g := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.03, 0.05, 0.18, 0.10))
	gr.set_color(1, Color(0.03, 0.05, 0.18, 0.80))
	g.gradient = gr
	g.fill_from = Vector2(0, 0.35)
	g.fill_to = Vector2(0, 1)
	shade.texture = g
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/art/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(logo)
	logo.anchor_left = 0.5
	logo.anchor_right = 0.5
	logo.anchor_bottom = 0.56
	logo.offset_left = -330
	logo.offset_right = 330
	logo.offset_top = 14
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	title.add_child(row)
	row.anchor_left = 0.0
	row.anchor_right = 1.0
	row.anchor_top = 0.58
	row.anchor_bottom = 0.88
	for w in ["keeley", "sniper"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 190)
		b.add_theme_stylebox_override("normal", _style(Color(0.10, 0.09, 0.26, 0.78), Color(1, 1, 1, 0.35), 20))
		b.add_theme_stylebox_override("hover", _style(Color(0.70, 0.09, 0.17, 0.90), GOLD, 20, 4))
		b.add_theme_stylebox_override("focus", _style(Color(0.70, 0.09, 0.17, 0.55), GOLD, 20, 4))
		b.add_theme_stylebox_override("pressed", _style(Color(0.55, 0.05, 0.12, 0.95), GOLD, 20, 4))
		row.add_child(b)
		var im := TextureRect.new()
		im.texture = Actor.tex(w + "_idle")
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		im.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(im)
		im.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		im.offset_top = 10
		im.offset_bottom = -44
		var l := _label(b, w.to_upper(), 24, CREAM)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_top = -44
		l.offset_bottom = -8
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(func() -> void: get_parent().start(w))
		if w == "keeley":
			b.grab_focus.call_deferred()
	var t := _label(title, "Choose who leads the way, then wander wherever you like", 20, CREAM)
	t.anchor_top = 0.90
	t.anchor_right = 1.0
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func close_title() -> void:
	var t := title
	title = null
	_hud.visible = true
	var tw := create_tween()
	tw.tween_property(t, "modulate:a", 0.0, 0.7)
	tw.tween_callback(t.queue_free)


# ------------------------------------------------------------ banner, prompt, help
func _build_banner() -> void:
	_name = _label(_hud, "", 44, CREAM, 12)
	_name.anchor_right = 1.0
	_name.offset_top = 54
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note = _label(_hud, "", 20, GOLD, 8)
	_note.anchor_right = 1.0
	_note.offset_top = 112
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.modulate.a = 0.0
	_note.modulate.a = 0.0


func banner(a: String, b: String) -> void:
	_name.text = a
	_note.text = b
	_ban_t = 4.2


func enter(p: Dictionary) -> void:
	if p.name != _place:
		_place = p.name
		banner(p.name, p.note)


func _build_prompt() -> void:
	_prompt_box = PanelContainer.new()
	_prompt_box.add_theme_stylebox_override("panel", _style(Color(0.08, 0.07, 0.22, 0.82), GOLD, 16, 2, 16))
	_prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_prompt_box)
	_prompt_box.anchor_left = 0.5
	_prompt_box.anchor_right = 0.5
	_prompt_box.anchor_top = 1.0
	_prompt_box.anchor_bottom = 1.0
	_prompt_box.offset_top = -92
	_prompt_box.offset_bottom = -52
	_prompt_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt = _label(_prompt_box, "", 20, CREAM, 0)
	_prompt_box.visible = false


func prompt(t: String) -> void:
	_prompt_box.visible = t != ""
	if t != "":
		_prompt.text = t if touch else "E   " + t
	if _btns.has("act"):
		_btns.act.visible = t != ""


func _build_help() -> void:
	_help = PanelContainer.new()
	_help.add_theme_stylebox_override("panel", _style(Color(0.08, 0.07, 0.22, 0.66), Color(1, 1, 1, 0.18), 14, 1, 16))
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_help)
	_help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_help.offset_left = 16
	_help.offset_top = -16
	_help.offset_bottom = -16
	_help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var l := _label(_help, "WASD  walk      Shift  run      Space  jump\nMouse  look      Wheel  zoom      F / click  bark\nE  talk, ride, climb aboard      C  bow\nTab  swap dogs      M  map      T  change the time\nN  music      F11  full screen      H  hide this", 16, CREAM, 0)
	l.add_theme_constant_override("line_spacing", 5)
	_help.visible = not touch


func toggle_help() -> void:
	_help.visible = not _help.visible


# ------------------------------------------------------------ speech
func _make_bubble() -> Dictionary:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(Color(1.0, 0.985, 0.95, 0.97), INK, 16, 3, 14))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(p)
	var l := _label(p, "", 18, INK, 0)
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(-9, -2), Vector2(9, -2), Vector2(0, 13)])
	tail.color = INK
	p.add_child(tail)
	p.visible = false
	return {"box": p, "label": l, "tail": tail, "who": null, "t": 0.0}


func say(who: Actor, text: String, secs: float) -> void:
	if title != null:
		return
	var use = null
	for b in _bubbles:
		if b.who == who:
			use = b
	if use == null:
		for b in _bubbles:
			if b.t <= 0.0:
				use = b
				break
	if use == null:
		return
	use.who = who
	use.t = secs
	use.label.text = text
	use.box.size = Vector2.ZERO
	use.box.reset_size()


func woof(d: Dog) -> void:
	var s := Sprite3D.new()
	s.texture = load("res://assets/sprites/fx_bark.png")
	s.pixel_size = 0.0085
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.flip_h = d.act.side < 0.0
	d.add_child(s)
	s.position = Vector3(0, d.act.height() * 0.75, 0) + G.right * d.act.side * 1.05
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector3.ONE * 1.5, 0.3).from(Vector3.ONE * 0.6)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.3).set_delay(0.12)
	tw.tween_callback(s.queue_free)


## Paw prints stay in the snow behind you for a while.
func fx_step(p: Vector3, v: Vector3, hard: bool) -> void:
	if _paws == null:
		_paws = MultiMesh.new()
		_paws.transform_format = MultiMesh.TRANSFORM_3D
		var q := QuadMesh.new()
		q.orientation = PlaneMesh.FACE_Y
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.22, 0.30, 0.55, 0.42)
		m.albedo_texture = Mats.tex("blob")
		q.material = m
		_paws.mesh = q
		_paws.instance_count = 360
		for i in 360:
			_paws.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _paws
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-280, -20, -280), Vector3(560, 120, 560))
		G.world.add_child(mi)
	if hard or v.length() < 0.5 or p.y > G.ground(p.x, p.z) + 0.1:
		return
	var f := Vector3(v.x, 0, v.z).normalized()
	var s := f.cross(Vector3.UP)
	for k in [[-0.16, 0.0], [0.16, 0.42]]:
		var q: Vector3 = p + s * k[0] + f * k[1]
		q.y = G.ground(q.x, q.z) + 0.03
		var up := G.land.normal(q.x, q.z)
		var x := up.cross(f).normalized()
		_paws.set_instance_transform(_paw_n, Transform3D(Basis(x * 0.24, up, x.cross(up) * -0.32), q))
		_paw_n = (_paw_n + 1) % 360


# ------------------------------------------------------------ map
func _build_map() -> void:
	_map = _full(self)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.14, 0.72)
	_map.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed:
			toggle_map())
	var fr := Panel.new()
	fr.add_theme_stylebox_override("panel", _style(Color("#e9f0ff"), GOLD, 18, 5))
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(fr)
	fr.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	fr.offset_left = -345
	fr.offset_right = 345
	fr.offset_top = -345
	fr.offset_bottom = 345
	_map_tex = TextureRect.new()
	_map_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fr.add_child(_map_tex)
	_map_tex.position = Vector2(10, 10)
	_map_tex.size = Vector2(670, 670)
	_map_marks = Control.new()
	_map_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_marks.position = Vector2(10, 10)
	_map_marks.size = Vector2(670, 670)
	fr.add_child(_map_marks)
	_map_marks.draw.connect(_draw_map)
	_map.visible = false


func _mp(p: Vector3) -> Vector2:
	return (Vector2(p.x, p.z) / 490.0 + Vector2(0.5, 0.5)) * 670.0


func toggle_map() -> void:
	if title != null:
		return
	if _map_tex.texture == null:
		var img := G.land.map_image(280)
		var cut := img.get_region(Rect2i(17, 17, 246, 246))
		cut.resize(984, 984, Image.INTERPOLATE_CUBIC)
		_map_tex.texture = ImageTexture.create_from_image(cut)
	_map.visible = not _map.visible
	G.sfx.play("select")
	if _map.visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _draw_map() -> void:
	var m := _map_marks
	var rail := G.land.rail
	for i in range(0, rail.size(), 4):
		m.draw_circle(_mp(rail[i]), 1.7, Color(0.3, 0.16, 0.2, 0.8))
	for h in G.world.homes:
		var q := _mp(Vector3(h.pos.x, 0, h.pos.y))
		m.draw_rect(Rect2(q - Vector2(4, 3), Vector2(8, 7)), Color("#a4412f"))
		m.draw_colored_polygon(PackedVector2Array([q + Vector2(-6, -3), q + Vector2(6, -3), q + Vector2(0, -9)]), Color.WHITE)
	for r in G.deer:
		m.draw_circle(_mp(r.position), 3.0, Color("#8a5a2b"))
	for p in G.world.places:
		var c := _mp(Vector3(p.c.x, 0, p.c.y))
		m.draw_circle(c, 7.0, Color.WHITE)
		m.draw_circle(c, 5.0, RED)
		var w := _font.get_string_size(p.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var at := c + Vector2(-w * 0.5, -12 if p.name in ["The Elf Tavern", "Candy Cane Forest", "Santa's Workshop", "Sleigh Hangar"] else 24)
		at.x = clampf(at.x, 4.0, 666.0 - w)
		m.draw_string_outline(_font, at, p.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 7, Color(1, 1, 1, 0.92))
		m.draw_string(_font, at, p.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
	if G.train != null:
		m.draw_circle(_mp(G.train.cars[0].position), 7.0, Color("#146b4c"))
	var me := _mp(G.dog.position)
	var a := -G.dog.yaw
	var f := Vector2(0, -1).rotated(a)
	var s := f.orthogonal()
	m.draw_circle(me, 13.0 + sin(Time.get_ticks_msec() * 0.006) * 2.0, Color(1.0, 0.8, 0.3, 0.5))
	m.draw_colored_polygon(PackedVector2Array([me + f * 14, me + s * 9 - f * 8, me - f * 4, me - s * 9 - f * 8]), Color("#1c2f8a"))


# ------------------------------------------------------------ touch
func _build_touch() -> void:
	_pads = _full(_hud)
	_pads.draw.connect(func() -> void:
		if _stick_id >= 0:
			_pads.draw_circle(_stick_at, 74.0, Color(1, 1, 1, 0.16))
			_pads.draw_arc(_stick_at, 74.0, 0, TAU, 40, Color(1, 1, 1, 0.4), 3.0, true)
			_pads.draw_circle(_stick_at + touch_move * Vector2(1, -1) * 60.0, 32.0, Color(1, 1, 1, 0.5)))
	var defs := [["jump", "JUMP", Vector2(-118, -124), 96], ["bark", "WOOF", Vector2(-226, -92), 80], ["act", "GO", Vector2(-104, -226), 80], ["map", "MAP", Vector2(-78, 48), 58], ["swap", "SWAP", Vector2(-144, 48), 58], ["time", "TIME", Vector2(-210, 48), 58]]
	for d in defs:
		var b := Button.new()
		b.text = d[1]
		b.focus_mode = Control.FOCUS_NONE
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		b.add_theme_font_override("font", _font)
		b.add_theme_font_size_override("font_size", 18 if d[3] > 60 else 14)
		var c := RED if d[0] in ["jump", "act"] else Color("#1f2a63")
		for s in ["normal", "hover", "focus"]:
			b.add_theme_stylebox_override(s, _style(Color(c, 0.72), Color(1, 1, 1, 0.6), d[3] / 2, 2, 2))
		b.add_theme_stylebox_override("pressed", _style(Color(c.lightened(0.25), 0.9), GOLD, d[3] / 2, 3, 2))
		_hud.add_child(b)
		var top: bool = d[2].y > 0
		b.set_anchors_preset(Control.PRESET_TOP_RIGHT if top else Control.PRESET_BOTTOM_RIGHT)
		b.offset_left = d[2].x
		b.offset_top = d[2].y
		b.offset_right = d[2].x + d[3]
		b.offset_bottom = d[2].y + d[3]
		_btns[d[0]] = b
		var n: String = d[0]
		b.pressed.connect(func() -> void: get_parent().press(n))
	_btns.act.visible = false


func touch_event(e: InputEvent) -> void:
	if not touch or blocking():
		return
	var w := get_viewport().get_visible_rect().size.x
	if e is InputEventScreenTouch:
		if e.pressed:
			if e.position.x < w * 0.45 and _stick_id < 0:
				_stick_id = e.index
				_stick_at = e.position
				touch_move = Vector2.ZERO
			elif _cam_id < 0:
				_cam_id = e.index
		else:
			if e.index == _stick_id:
				_stick_id = -1
				touch_move = Vector2.ZERO
			if e.index == _cam_id:
				_cam_id = -1
		_pads.queue_redraw()
	elif e is InputEventScreenDrag:
		if e.index == _stick_id:
			var v: Vector2 = (e.position - _stick_at) / 60.0
			touch_move = (v * Vector2(1, -1)).limit_length(1.0)
			_pads.queue_redraw()
		elif e.index == _cam_id:
			G.dog.orbit(e.relative * 0.0062)


# ------------------------------------------------------------ frame
func _process(dt: float) -> void:
	_ban_t = maxf(0.0, _ban_t - dt)
	var a := clampf(minf(_ban_t / 0.8, (4.2 - _ban_t) / 0.4), 0.0, 1.0)
	_name.modulate.a = a
	_note.modulate.a = a
	if _map.visible:
		_map_marks.queue_redraw()
	if title != null:
		return
	_clock.text = G.day.label()
	_clock.offset_top = 112 if touch else 12
	var scr := get_viewport().get_visible_rect().size
	for b in _bubbles:
		if b.t <= 0.0:
			b.box.visible = false
			b.who = null
			continue
		b.t -= dt
		var w: Actor = b.who
		if not is_instance_valid(w):
			b.t = 0.0
			continue
		var top := w.global_position + Vector3(0, w.height() + 0.12, 0)
		if G.cam.is_position_behind(top) or not w.visible or G.cam.position.distance_to(top) > 28.0:
			b.box.visible = false
			continue
		var p := G.cam.unproject_position(top)
		var s: Vector2 = b.box.size
		b.box.visible = p.x > -40.0 and p.x < scr.x + 40.0
		var x := clampf(p.x - s.x * 0.5, 8.0, scr.x - s.x - 8.0)
		b.box.position = Vector2(x, maxf(8.0, p.y - s.y - 14.0))
		b.tail.position = Vector2(clampf(p.x - x, 18.0, s.x - 18.0), s.y + 1.0)
		b.box.modulate.a = clampf(b.t / 0.35, 0.0, 1.0)
