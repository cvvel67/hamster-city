class_name Cards
extends RefCounted
## Content of the cards that appear in the middle of the screen: level-ups, discoveries, coming home.


static func _center(v: VBoxContainer, c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(c)
	return c


static func _head(v: VBoxContainer, text: String, size := 60) -> Label:
	var t := Ui.title(text, size)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	return t


static func _sub(v: VBoxContainer, text: String, size := 37) -> Label:
	var t := Ui.para(text, size)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	return t


static func _ok(ui: GameUi, v: VBoxContainer, text := "", then := Callable()) -> Btn:
	var b := Btn.make(text if text != "" else Loc.t("ui.ok"), Ui.ORANGE, 48, 80, 26)
	b.pressed.connect(func() -> void:
		ui.dismiss()
		if then.is_valid():
			then.call())
	_center(v, b)
	return b


## First words of a new town: what the clock is about and what the place is called.
static func intro(ui: GameUi, v: VBoxContainer) -> void:
	_center(v, Ui.icon("clock", 250))
	_head(v, "Hamster City", 76)
	_sub(v, Loc.t("card.intro"), 40)
	v.add_child(Ui.space(0, 6))
	_sub(v, Loc.t("card.intro.name"), 34)
	var n := _field(Game.city.s.name, 18)
	v.add_child(n)
	_ok(ui, v, Loc.t("card.intro.go"), func() -> void:
		var t := n.text.strip_edges()
		if t != "":
			Game.city.s.name = t
			for e: Dictionary in Game.city.s.chronicle:
				if e.k == "founded":
					e.a = [t]
		Game.city.s.flags["named"] = true
		Game.save_soon()
		ui.hud.tuck(false))


## A field for a short name with the look of the rest of the paper.
static func _field(text: String, most: int) -> LineEdit:
	var n := LineEdit.new()
	n.text = text
	n.max_length = most
	n.alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.select_all_on_focus = true
	n.add_theme_font_override("font", Ui.bold)
	n.add_theme_font_size_override("font_size", 48)
	return n


static func rename(ui: GameUi, v: VBoxContainer, r: Resident) -> void:
	_center(v, Face.of(r, 230))
	_head(v, Loc.t("people.rename"), 52)
	var n := _field(r.name, 16)
	v.add_child(n)
	var h := Ui.row(18)
	v.add_child(h)
	var d := Btn.make("", Ui.CREAM, 40, 30, 20)
	d.pic("toy_dice", 56)
	d.word(Loc.t("people.dice"), 40)
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.pressed.connect(func() -> void: n.text = Game.city.pop.fresh_name(Population.LITTLE if r.kid > 0.0 else Population.NAMES))
	h.add_child(d)
	var ok := Btn.make(Loc.t("wear.done"), Ui.ORANGE, 42, 30, 20)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.pressed.connect(func() -> void:
		Game.city.pop.rename(r, n.text)
		Game.save_soon()
		ui.dismiss()
		ui.show_resident(r))
	h.add_child(ok)


# --- the morning after ---------------------------------------------------------------------------------

## Picture of the dance and what it has left behind.
static func feast(ui: GameUi, v: VBoxContainer, got: Dictionary) -> void:
	var city := Game.city
	var big: bool = got.get("festyn", false)
	var id: String = Defs.feast_of[got.season].moment if got.has("season") else (Defs.feast_of[city.season].moment if city.feasts.step() >= 2 else "")
	var tex := Polaroid.texture(city, id) if id != "" else null
	if tex:
		_center(v, Polaroid.make(tex, Loc.t("feast." + city.season), 520.0, 40))
	else:
		_center(v, Ui.icon("trophy" if big else "feast_%s_%s" % [got.season, "abc"[int(got.look)]], 300))
	if big:
		_head(v, Loc.t("card.festyn", [city.s.festyns]))
		_sub(v, Loc.t("card.festyn.d"))
		_center(v, Ui.chip("ribbon", Loc.t("festyn." + got.ribbon), Color("e3efcb"), Ui.INK, 36))
		_ok(ui, v, "", func() -> void: ui.fly("acorns", 5, ui.root.size * Vector2(0.5, 0.45)))
		return
	_head(v, Loc.t("card.feast", [Loc.t("feast." + got.season), int(got.n)]))
	_sub(v, Loc.t("card.feast." + got.season))
	var h := Ui.row(26)
	h.add_child(Ui.amount("acorns", "+%d" % int(got.acorns), 46, 84))
	if got.has("ideas"):
		h.add_child(Ui.amount("ideas", "+" + Loc.num(got.ideas), 46, 84))
	_center(v, h)
	var pay := func() -> void: ui.fly("acorns", int(got.acorns), ui.root.size * Vector2(0.5, 0.45))
	if not got.has("decor"):
		_ok(ui, v, "", pay)
		return
	var c := Ui.card(20, Ui.WHITE, 36)
	c.add_child(Ui.row(18, [Ui.icon("decor_" + got.decor, 150), Ui.wide(Ui.col(2, [Ui.label(Loc.t("d." + got.decor), 40, Ui.INK, true), Ui.para(Loc.t("feast.free"), 32)]))]))
	(c.get_child(0).get_child(1) as VBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(c)
	var r := Ui.row(18)
	v.add_child(r)
	var later := Btn.make(Loc.t("feast.later"), Ui.CREAM, 40, 30, 24)
	later.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	later.pressed.connect(func() -> void:
		ui.dismiss()
		pay.call())
	r.add_child(later)
	var now := Btn.make(Loc.t("feast.place"), Ui.ORANGE, 42, 30, 24)
	now.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	now.pressed.connect(func() -> void:
		ui.dismiss()
		pay.call()
		ui.place(ui.placer.decorate.bind(String(got.decor))))
	r.add_child(now)


# --- little ones and rare coats ----------------------------------------------------------------------

static func rare(ui: GameUi, v: VBoxContainer, r: Resident, id: String) -> void:
	_sub(v, Loc.t("card.rare"), 40)
	_center(v, Face.of(r, 340))
	_head(v, GameUi.Ui_name(r))
	_center(v, Ui.chip("", "%s: %s" % [Loc.t("people.coat"), Loc.t("coat." + id).to_lower()], Color("ece2f5"), Ui.INK, 36))
	_sub(v, Loc.t("coat.%s.d" % id))
	var d: Dictionary = Defs.coat_of[id]
	_sub(v, Loc.t("coats.gift"), 32)
	_center(v, Ui.chip("gift", fx_text(d.gift, d.v), Color("e3efcb"), Ui.INK, 36))
	_ok(ui, v, Loc.t("card.rare.ok"), func() -> void: ui.show_resident(r))


static func kid(ui: GameUi, v: VBoxContainer, r: Resident) -> void:
	_sub(v, Loc.t("card.kid"), 40)
	var h := Ui.row(18)
	var city := Game.city
	var who: Array = r.carers.map(func(id: int) -> Resident: return city.pop.by_id(id))
	h.add_child(Face.of(who[0], 200))
	h.add_child(Face.of(r, 270))
	h.add_child(Face.of(who[1], 200))
	_center(v, h)
	_head(v, r.name)
	_sub(v, Loc.t("card.kid.d", [GameUi.Ui_name(who[0]), GameUi.Ui_name(who[1])]))
	_ok(ui, v, Loc.t("card.kid.ok"), func() -> void: ui.show_resident(r))


## Three ways to grow up. The choice is made by the player and cannot be repeated.
static func grow(ui: GameUi, v: VBoxContainer, r: Resident) -> void:
	var city := Game.city
	_center(v, Face.of(r, 240))
	_head(v, Loc.t("card.grow", [r.name]))
	_sub(v, Loc.t("card.grow.d"))
	var ways := city.bonds.ways(r)
	for i in ways.size():
		var w: Dictionary = ways[i]
		var b := Btn.make("", Ui.WHITE, 36, 20, 16)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 178
		b.box.alignment = BoxContainer.ALIGNMENT_BEGIN
		b.box.offset_left = 22
		b.box.offset_right = -22
		b.box.add_theme_constant_override("separation", 20)
		b.box.add_child(Face.of(city.pop.by_id(int(w.like)), 128) if int(w.like) else Ui.icon("sprout", 128))
		var c := Ui.col(4)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.box.add_child(c)
		c.add_child(Ui.label(Loc.t("card.grow.as", [GameUi.Ui_name(city.pop.by_id(int(w.like)))]) if int(w.like) else Loc.t("card.grow.own"), 30, Ui.SOFT, true))
		c.add_child(Ui.row(12, [Ui.glyph(Ui.G_STAR, 36, Ui.GOLD), Ui.label(Loc.t("talent." + w.talent), 40, Ui.INK, true), Ui.label(Loc.t("card.grow.level", [w.level]), 30, Ui.SOFT)]))
		var t: Dictionary = Defs.trait_of[w.trait_id]
		c.add_child(Ui.para("%s: %s" % [Loc.t("trait." + w.trait_id), Loc.t("trait.fx." + t.effect, [roundi(float(t.value) * 100.0)]).to_lower()], 29, Ui.INK if t.has("raised") else Ui.SOFT))
		b.pressed.connect(func() -> void:
			if city.bonds.grow_up(r, i):
				ui.dismiss()
				ui.show_resident(r))
		v.add_child(b)
	var later := Btn.make(Loc.t("ui.later"), Ui.CREAM, 38, 60, 16)
	later.pressed.connect(ui.dismiss)
	_center(v, later)


static func level_up(ui: GameUi, v: VBoxContainer, d: Dictionary) -> void:
	var f := Bloom.new()
	f.custom_minimum_size = Vector2(300, 300)
	f.level = d.level
	f._label.add_theme_font_size_override("font_size", 112)
	f.disabled = true
	_center(v, f)
	f.value = 1.0
	_head(v, Loc.t("card.level", [d.level]))
	var gifts := Ui.row(34)
	gifts.add_child(Ui.amount("seeds", "+" + Loc.num(d.seeds), 48, 76))
	if int(d.acorns) > 0:
		gifts.add_child(Ui.amount("acorns", "+%d" % int(d.acorns), 48, 76))
	_center(v, gifts)
	var list: Array = d.unlocks
	if list.size() > 0:
		_sub(v, Loc.t("card.new"))
		var g := Ui.grid(mini(list.size(), 3), 18)
		for u: Dictionary in list.slice(0, 6):
			g.add_child(unlock_tile(u))
		_center(v, g)
	_ok(ui, v, "", func() -> void:
		ui.fly("seeds", 10, ui.root.size * 0.5)
		if int(d.acorns) > 0:
			ui.fly("acorns", int(d.acorns), ui.root.size * 0.5, 0.2))


static func unlock_tile(u: Dictionary, px := 170.0) -> Control:
	var p := Ui.card(18, Ui.PAPER_LOW, 36)
	p.custom_minimum_size.x = 248
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var c := Ui.col(4)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	var pic := ""
	var t := ""
	match String(u.kind):
		"building":
			pic = Ui.building_icon(u.id)
			t = Loc.t("b." + u.id)
		"decor":
			pic = "decor_" + u.id
			t = Loc.t("d." + u.id)
		"region":
			pic = "r_" + u.id
			t = Loc.t("reg." + u.id)
		"district":
			pic = "gate_craft"
			t = Loc.t("unlock.district")
		"toy":
			pic = "tin_" + u.id
			t = Loc.t("toy." + u.id)
		"stage":
			pic = Ui.building_icon(u.id, u.n)
			t = Loc.t("unlock.stage", [Loc.t("b." + u.id), u.n])
	c.add_child(Ui.icon(pic, px))
	var l := Ui.label(t, 30, Ui.INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 208
	c.add_child(l)
	if u.get("more", false):
		var m := Ui.label(Loc.t("card.more"), 27, Ui.GREEN.darkened(0.1), true)
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(m)
	p.add_child(c)
	return p


## All eight pieces lie together at last.
static func postcard(ui: GameUi, v: VBoxContainer) -> void:
	_head(v, Loc.t("postcard.done"))
	v.add_child(Postcard.make(range(8)))
	_sub(v, Loc.t("postcard.tale"), 36)
	_center(v, Ui.amount("acorns", "+8", 48, 76))
	_ok(ui, v, "", func() -> void: ui.fly("acorns", 8, ui.root.size * 0.5))


## A page of the album, either fresh from the camera or looked at again.
static func moment(ui: GameUi, v: VBoxContainer, id: String, fresh: bool, got := {}) -> void:
	var e: Dictionary = Game.city.s.album.get(id, {})
	if fresh:
		_sub(v, Loc.t("card.moment"))
	var p := _center(v, Polaroid.make(Polaroid.texture(Game.city, id), Loc.t("m." + id), 640.0, 50))
	p.pivot_offset = Vector2(350, 400)
	p.rotation = deg_to_rad(-1.6)
	_sub(v, Loc.t("m.%s.d" % id), 36)
	var line := Loc.t("moments.caption", [Loc.t("season." + String(e.get("season", "spring"))), int(e.get("day", 1))])
	var who := Polaroid.who(e)
	_sub(v, "%s\n%s" % [who, line] if who != "" else line, 31)
	if fresh:
		var h := Ui.row(34)
		h.add_child(Ui.amount("acorns", "+%d" % int(got.get("acorns", 0)), 46, 72))
		h.add_child(Ui.amount("ideas", "+" + Loc.num(got.get("ideas", 0.0)), 46, 72))
		_center(v, h)
	_ok(ui, v, Loc.t("card.to_album") if fresh else "", func() -> void:
		if fresh:
			ui.fly("acorns", int(got.get("acorns", 0)), ui.root.size * 0.5))


static func treasure(ui: GameUi, v: VBoxContainer, id: String) -> void:
	_sub(v, Loc.t("card.treasure"))
	var i := _center(v, Ui.icon(id, 330))
	i.create_tween().set_loops().tween_property(i, "modulate", Color(1.06, 1.06, 1.0), 0.8)
	_head(v, Loc.t("t." + id))
	for st: Dictionary in Defs.sets:
		if st.items.has(id):
			var have: int = st.items.filter(func(t: String) -> bool: return Game.city.s.treasures.has(t)).size()
			_sub(v, "%s  %d/%d" % [Loc.t("set." + st.id), have, st.items.size()])
			var r := Ui.row(10)
			for t: String in st.items:
				var p := Ui.icon(t, 96)
				if not Game.city.s.treasures.has(t):
					p.modulate = Color(0.25, 0.17, 0.1, 0.22)
				r.add_child(p)
			_center(v, r)
	_ok(ui, v, Loc.t("card.keep"))


static func set_done(ui: GameUi, v: VBoxContainer, id: String) -> void:
	for st: Dictionary in Defs.sets:
		if st.id != id:
			continue
		var r := Ui.row(6)
		for t: String in st.items:
			r.add_child(Ui.icon(t, 140))
		_center(v, r)
		_head(v, Loc.t("card.set"))
		_sub(v, Loc.t("set." + id), 44)
		_center(v, Ui.chip(Ui.G_STAR, fx_text(st.effect, st.value), Color("e3efcb"), Ui.INK, 36))
		_center(v, Ui.amount("acorns", "+3", 48, 76))
	_ok(ui, v)


static func region(ui: GameUi, v: VBoxContainer, id: String) -> void:
	_center(v, Ui.icon("r_" + id, 300))
	_sub(v, Loc.t("card.region"))
	_head(v, Loc.t("reg." + id), 72)
	_sub(v, Loc.t("reg.%s.d" % id))
	var g := Ui.grid(3, 18)
	for d: Dictionary in Defs.buildings:
		if d.region == id:
			g.add_child(unlock_tile({kind = "building", id = d.id}))
	_center(v, g)
	_ok(ui, v, Loc.t("card.explore"))


static func hero(ui: GameUi, v: VBoxContainer, id: String) -> void:
	for r in Game.city.s.residents:
		if r.hero == id:
			_center(v, Face.of(r, 340))
	_sub(v, Loc.t("card.hero"))
	_head(v, Loc.t("h." + id))
	_sub(v, "„%s”" % Loc.t("h.%s.d" % id) if Loc.lang == "pl" else Loc.t("h.%s.d" % id))
	_ok(ui, v, Loc.t("card.welcome"))


static func fx_text(effect: String, value: float) -> String:
	var a := ""
	match effect:
		"mood", "beds", "crew":
			a = Loc.dec(value)
		"boost":
			a = Loc.time(value)
		_:
			a = str(roundi(value * 100.0))
	return Loc.t("fx." + effect, [a])


# --- coming home ----------------------------------------------------------------------------------------------------

## Everything here has already been added to the town; the card only tells the story.
static func welcome(ui: GameUi, v: VBoxContainer, r: Dictionary) -> void:
	var city := Game.city
	v.add_theme_constant_override("separation", 20)
	_head(v, Loc.t("back.title"), 64)
	_sub(v, Loc.t("back.gone", [Loc.time(r.gap)]))
	_center(v, Spring.make(r))
	var purse := Ui.paper(30, 44, true)
	var ph := Ui.row(24)
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	var seeds := Ui.amount("seeds", "0", 72, 112)
	ph.add_child(seeds)
	if float(r.ideas) >= 1.0:
		ph.add_child(Ui.amount("ideas", "+" + Loc.num(r.ideas), 48, 84))
	purse.add_child(ph)
	v.add_child(purse)
	var count: Label = seeds.get_child(1)
	count.create_tween().tween_method(func(x: float) -> void: count.text = "+" + Loc.num(x), 0.0, float(r.seeds), 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# what was made, most valuable first
	var made := []
	for g in Defs.goods.size():
		if r.made[g] >= 1.0:
			made.append([r.made[g] * city.eco.price[g], g])
	made.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	if made.size() > 0:
		var g := Ui.grid(4, 12)
		for e: Array in made.slice(0, 8):
			var a := Ui.amount(Defs.goods[e[1]].id, Loc.num(r.made[e[1]]), 34, 62)
			a.custom_minimum_size.x = 186
			g.add_child(a)
		_center(v, g)
	var busy := {}
	for e: Array in r.journal:
		if e[0] == "toy_done" and not String(e[1].key).begins_with("k"):
			busy[e[1].id] = busy.get(e[1].id, 0) + 1
	if busy.size() > 0:
		var h := Ui.row(18, [Ui.label(Loc.t("back.toys"), 32, Ui.SOFT, true)])
		for id: String in busy:
			h.add_child(Ui.amount("tin_" + id, str(busy[id]), 34, 74))
		_center(v, h)
	var news := Ui.col(10)
	news.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var who: String = r.get("guest", "")
	if who != "":
		news.add_child(_news_row(["guest_" + who, Loc.t("guests.now", [Loc.t("guest." + who)])]))
	var advice := _advice(r)
	for e: Array in _news(r).slice(0, 5 - int(who != "") - int(advice.size() > 0)):
		news.add_child(_news_row(e))
	if news.get_child_count() > 0:
		v.add_child(news)
	if advice.size() > 0:
		var p := Ui.card(24, Color("fbe7b4"), 34)
		var h := Ui.row(16, [Ui.icon(advice[0], 84)])
		h.add_child(Ui.para(advice[1], 33, Ui.INK))
		p.add_child(h)
		v.add_child(p)
	_ok(ui, v, Loc.t("back.go"), func() -> void:
		ui.fly("seeds", 14, ui.root.size * 0.5)
		if advice.size() > 2 and city.by_id.has(advice[2]):
			ui.look_at_building(city.by_id[advice[2]], 26.0))


static func _news_row(e: Array) -> Control:
	var h := Ui.row(16)
	h.add_child(Ui.icon(e[0], 66) if String(e[0]).length() > 1 else Ui.glyph(e[0], 44, Ui.SOFT))
	h.add_child(Ui.para(e[1], 34, Ui.INK))
	return h


## What happened meanwhile, the most important first: the player's own plans before gifts and gossip. Things of one
## kind share a line. [picture, text]
static func _news(r: Dictionary) -> Array:
	var city := Game.city
	var rows := []                      # [rank, picture, text]
	var grown := []
	var gifts := []
	var seen := {}
	var pals: int = r.journal.filter(func(e: Array) -> bool: return e[0] == "friends").size()
	for x in city.bonds.kids():
		if city.bonds.due(x):
			rows.append([5, "sprout", Loc.t("back.grown", [x.name])])
	for e: Array in r.journal:
		var d: Dictionary = e[1]
		match String(e[0]):
			"plan_ready":
				rows.append([0, Note.picture(d.plan), Loc.t("toast.plan_ready", [Note.words(d.plan)])])
			"built":
				rows.append([1, Ui.building_icon(d.type), Loc.t("back.built", [Loc.t("b." + d.type)])])
			"upgraded":
				grown = grown.filter(func(u: Dictionary) -> bool: return int(u.id) != int(d.id)) + [d]
			"plan_go":
				if d.plan.kind == "up" and not r.journal.any(func(x: Array) -> bool: return x[0] == "upgraded" and int(x[1].id) == int(d.plan.what)):
					rows.append([3, Note.picture(d.plan), Loc.t("back.plan", [Note.words(d.plan)])])
			"gate_grows":
				if d.first:
					rows.append([4, "sign_" + city.districts.theme(d.region), Loc.t("back.gate", [Loc.t("reg." + d.region)])])
			"balloon":
				if d.get("back", false):
					rows.append([4, "v_balloon", Loc.t("toast.balloon")])
			"boat":
				rows.append([7, "v_boat", Loc.t("back.boat")])
			"treasure":
				if d.fresh and not gifts.has(d.id):
					gifts.append(d.id)
			"feast_step":
				rows.append([9, "b_square_1", Loc.t("toast.feast_ready") if int(d.step) == Feasts.STEPS else Loc.t("back.feast")])
			"skilled":
				var who := city.pop.by_id(d.id)
				if who and not seen.has("skilled"):
					seen["skilled"] = true
					rows.append([10, "star", Loc.t("toast.skilled", [GameUi.Ui_name(who), d.level])])
	if grown.size() == 1:
		rows.append([2, Ui.building_icon(grown[0].type, grown[0].level), Loc.t("back.upgraded", [Loc.t("b." + grown[0].type), grown[0].level])])
	elif grown.size() > 1:
		rows.append([2, Ui.building_icon(grown[-1].type, grown[-1].level), Loc.t("back.upgrades", [", ".join(grown.map(func(u: Dictionary) -> String: return "%s (%d)" % [Loc.t("b." + u.type), u.level]))])])
	if gifts.size() > 0:
		rows.append([8, gifts[0], Loc.t("back.treasure" if gifts.size() == 1 else "back.treasures", [", ".join(gifts.map(func(t: String) -> String: return Loc.t("t." + t)))])])
	if pals > 0:
		rows.append([11, "i_friends", Loc.t("back.friends", [pals])])
	if int(r.arrived) > 0:
		rows.append([6, "gear_c_sack", Loc.t("back.arrived", [r.arrived])])
	for i in rows.size():
		rows[i][0] = rows[i][0] * 100 + i
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return rows.map(func(x: Array) -> Array: return x.slice(1))


## One useful hint about what held the town back.
static func _advice(r: Dictionary) -> Array:
	var city := Game.city
	if r.capped:
		return ["clock", Loc.t("back.capped")]
	var full: Array = r.full.filter(func(g: String) -> bool: return Defs.goods[Defs.gi(g)].cat != "raw")
	if full.size() > 0:
		return [full[0], Loc.t("back.full", [Loc.t("g." + full[0])]), city.first("tin_store").id if city.first("tin_store") else 0]
	var low := 1.0
	var who: Building = null
	for id: int in r.use:
		if city.by_id.has(id) and r.use[id] < low:
			low = r.use[id]
			who = city.by_id[id]
	if who and low < 0.6 and who.def.has("in"):
		return [Ui.building_icon(who.type, who.level), Loc.t("back.idle", [Loc.t("b." + who.type), Loc.pct(low)]), who.id]
	if float(r.market) > 0.97 and city.first("market"):
		return [Ui.building_icon("market"), Loc.t("back.market"), city.first("market").id]
	return []


## The alarm clock spring as a gauge: how much of the eight hours was used.
class Spring extends Control:
	var share := 0.0
	var shown := 0.0
	var text := ""

	static func make(r: Dictionary) -> Spring:
		var s := Spring.new()
		s.custom_minimum_size = Vector2(760, 132)
		s.share = clampf(float(r.counted) / Defs.MAX_AWAY, 0.0, 1.0)
		s.text = Loc.t("back.worked", [Loc.time(r.counted), Loc.pct(r.efficiency)])
		return s

	func _process(dt: float) -> void:
		shown = move_toward(shown, share, dt * 0.9)
		queue_redraw()

	func _draw() -> void:
		var y := 46.0
		var x0 := 96.0
		var x1 := size.x - 16.0
		var n := 22
		var pts := PackedVector2Array()
		var on := PackedVector2Array()
		for i in n * 12 + 1:
			var u := float(i) / (n * 12)
			var p := Vector2(lerpf(x0, x1, u) + cos(u * n * TAU) * 9.0, y + sin(u * n * TAU) * 25.0)
			pts.append(p)
			if u <= shown:
				on.append(p)
		draw_polyline(pts, Color("dcc79c"), 7.0, true)
		if on.size() > 2:
			draw_polyline(on, Ui.GOLD.darkened(0.06), 9.0, true)
		draw_texture_rect(Ui.tex("clock"), Rect2(-6, y - 48, 96, 96), false)
		var w := Ui.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		draw_string(Ui.bold, Vector2((size.x - w) * 0.5, 122), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Ui.SOFT)
