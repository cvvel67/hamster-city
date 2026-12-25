class_name Polaroid
extends PanelContainer
## Instant picture with a paper rim: a photograph from the album or a page that is still empty.

static var _cache := {}


static func texture(city: City, id: String) -> Texture2D:
	var f := Moments.file_of(city, id)
	var key := "%s#%d" % [f, int(city.s.album.get(id, {}).get("n", 0))]
	if not _cache.has(key):
		var im := Image.load_from_file(f) if FileAccess.file_exists(f) else null
		if _cache.size() > 40:
			_cache.clear()
		_cache[key] = ImageTexture.create_from_image(im) if im else null
	return _cache[key]


static func make(tex: Texture2D, caption := "", px := 280.0, size := 27, lines := 1) -> Polaroid:
	var p := Polaroid.new()
	var b := Ui.flat(Ui.WHITE, 14, Color("e9d9b8"), 2)
	b.shadow_color = Color(0.35, 0.22, 0.1, 0.22)
	b.shadow_size = 8
	b.shadow_offset = Vector2(0, 5)
	b.content_margin_left = px * 0.055
	b.content_margin_right = px * 0.055
	b.content_margin_top = px * 0.055
	b.content_margin_bottom = px * 0.05
	p.add_theme_stylebox_override("panel", b)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var v := Ui.col(int(px * 0.03))
	p.add_child(v)
	if tex:
		var t := TextureRect.new()
		t.texture = tex
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.custom_minimum_size = Vector2(px, px)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		v.add_child(t)
	else:
		var e := PanelContainer.new()
		e.add_theme_stylebox_override("panel", Ui.flat(Color("ecdcb8"), 8))
		e.custom_minimum_size = Vector2(px, px)
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var g := Ui.glyph(Ui.G_CAMERA, int(px * 0.34), Color("cbb487"))
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		e.add_child(g)
		v.add_child(e)
	if caption != "":
		var l := Ui.label(caption, size, Ui.INK, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(px, size * lines * 1.22)
		v.add_child(l)
	return p


## "Kluska, Precel i Gucio"
static func who(e: Dictionary) -> String:
	var n: Array = e.get("who", [])
	if n.is_empty():
		return ""
	if n.size() == 1:
		return n[0]
	return "%s %s %s" % [", ".join(n.slice(0, n.size() - 1)), Loc.t("and"), n[-1]]
