extends Sheet
## A talk with the traveller at the square: what they say, what can be answered and what it changes.

const PACE := 52.0                    # letters a second
const PICS := {"arrival": Ui.G_PERSON, "luck": "gift", "orders": "mail", "caravan": "v_caravan", "price": "seeds", "offline": Ui.G_MOON, "boost": Ui.G_BOOST, "mood": Ui.G_MOOD, "build": "hammer", "learn": "star", "mid": "planks", "raw": "grain", "product": "buns", "beauty": "decor_tulips", "idea": "ideas", "throughput": "b_market_1", "store": Ui.G_STORE, "logistics": Ui.G_ROUTE, "cost": "hammer"}

var id := ""
var g: Dictionary
var ch := -1
var got := {}
var _said := false


func prepare() -> void:
	id = city.guests.who()
	g = Defs.guest_of[id]
	ch = city.guests.chapter()
	title = Loc.t("guest." + id)
	pic = "guest_" + id
	share = 0.60
	var v := ui.view.visitors
	v.settle()
	v.portrait()


func shut() -> void:
	ui.view.visitors.farewell()
	super()


func on_event(kind: String, _d: Dictionary) -> void:
	if kind == "guest_gone":
		ui.close.call_deferred()


func build() -> void:
	if city.guests.waiting():
		_question()
	else:
		_answer()


func _question() -> void:
	var key := "guest.%s.c%d" % [id, ch + 1] if ch >= 0 else "guest.%s.f%d" % [id, int(city.s.guests.now.line) + 1]
	var h := Ui.row(14)
	body.add_child(h)
	if ch >= 0:
		h.add_child(Ui.wide(Ui.label(Loc.t(key + ".t"), Ui.L, Ui.INK, true)))
		h.add_child(Ui.chip("", Loc.t("guests.talks", [ch + 1]), Color("ece2f5")))
	else:
		h.add_child(Ui.chip("heart", Loc.t("guests.friend"), Color("f8d3c5")))
	if ch > 0:
		var last := int(city.guests.picks(id)[ch - 1])
		body.add_child(Ui.para(Loc.t(key + ".m" + "abc"[last]), 34))
	_speech(Loc.t(key))
	for i in city.guests.options().size():
		body.add_child(_option(i))
	var later := Ui.para(Loc.t("guests.later", [Loc.t("guest." + id)]), 29)
	later.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(later)


## Words appear while they are spoken; the voice belongs to the guest.
func _speech(text: String) -> void:
	var l := Ui.para(text, 39, Ui.INK)
	l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	body.add_child(l)
	var time := text.length() / PACE
	l.visible_ratio = 0.0
	l.create_tween().tween_property(l, "visible_ratio", 1.0, time)
	ui.view.visitors.speak(time + 0.6)
	Audio.play("v_" + id, -4.0)


func _option(i: int) -> Btn:
	var o: Dictionary = city.guests.options()[i]
	var b := Btn.make("", Ui.WHITE, 38, 30, 18)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.box.offset_left = 30
	b.box.offset_right = -30
	var v := Ui.col(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := Ui.label(Loc.t("guest.%s.%s%s" % [id, "c%d." % (ch + 1) if ch >= 0 else "f", "abc"[i]]), 38, Ui.INK, true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	_gains(v, o, city.guests.worth(o))
	var cost := city.guests.price(i)
	var why := Ui.label("", 30, Ui.RED, true)
	if not cost.is_empty():
		v.add_child(price(cost, 34))
	v.add_child(why)
	b.box.add_child(v)
	b.box.add_child(Ui.glyph(Ui.G_NEXT, 36, Ui.SOFT))
	live(func() -> void:
		var w := city.guests.why_not(i)
		why.visible = w in ["bed", "wound", "full"]
		if why.visible:
			why.text = Loc.t("guests." + w)
		b.modulate.a = 1.0 if w == "" else 0.72)
	b.pressed.connect(_choose.bind(i, b))
	spots["answer:%d" % i] = b
	return b


func _choose(i: int, b: Btn) -> void:
	if city.guests.why_not(i) != "":
		Audio.play("error", -4.0)
		return
	var from := b.global_position + b.size * 0.5
	got = city.guests.choose(i)
	if got.is_empty():
		return
	for k: String in ["seeds", "acorns", "ideas"]:
		if float(got.get(k, 0.0)) > 0.0:
			ui.fly(k, int(minf(got[k], 9.0)), from)
	scroll.scroll_vertical = 0
	rebuild()


func _answer() -> void:
	var pick := int(city.s.guests.now.get("said", 0))
	_speech(Loc.t("guest.%s.c%d.r%s" % [id, ch + 1, "abc"[pick]] if ch >= 0 else "guest.%s.fr" % id))
	if not got.is_empty():
		var c := Ui.card(24, Color("e6f0d2"), 34)
		var v := Ui.col(8)
		c.add_child(v)
		var o: Dictionary = (g.favours if ch < 0 else g.chapters[ch])[pick]
		_gains(v, o, got, true)
		body.add_child(c)
		if got.has("piece"):
			body.add_child(Ui.label(Loc.t("postcard.piece"), 36, Ui.INK, true))
			body.add_child(Postcard.make(city.guests.pieces(), int(got.piece), 760.0))
		if got.has("decor"):
			var k := Ui.card(24, Ui.WHITE, 34)
			var h := Ui.row(18, [Ui.icon("decor_" + got.decor, 150)])
			var words := Ui.col(2, [Ui.para(Loc.t("guests.keep", [Loc.t("d." + got.decor)]), 36, Ui.INK), Ui.para(Loc.t("guests.keep.d"), 31)])
			words.alignment = BoxContainer.ALIGNMENT_CENTER
			h.add_child(Ui.wide(words))
			k.add_child(h)
			body.add_child(k)
	var bye := Btn.make(Loc.t("guests.bye"), Ui.ORANGE, 46, 60, 24)
	bye.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bye.pressed.connect(ui.close)
	foot.add_child(bye)
	spots["bye"] = bye


## What an answer means, line by line.
static func _gains(v: VBoxContainer, o: Dictionary, w: Dictionary, done := false) -> void:
	var ink := Ui.GREEN.darkened(0.22)
	if o.has("perk"):
		v.add_child(_gain(PICS.get(o.perk, "star"), effect(o), ink, Loc.t("eff.always")))
	var pics := {"seeds": "seeds", "acorns": "acorns", "ideas": "ideas", "treasures": "gift", "finds": "gift", "hearts": "heart", "charge": Ui.G_BOOST, "kin": Ui.G_PERSON}
	for k: String in pics:
		if w.has(k) and (o.has(k) or done):
			var n := float(w[k]) if k != "kin" else 1.0
			if n > 0.0:
				v.add_child(_gain(pics[k], Loc.t("eff." + k, [Loc.num(n)]), ink))
	if w.has("goods"):
		var h := Ui.row(18)
		for id_: String in w.goods:
			h.add_child(Ui.amount(id_, "+" + Loc.num(w.goods[id_]), 33, 50, ink))
		v.add_child(h)


static func effect(o: Dictionary) -> String:
	var n := Loc.pct(float(o.v))
	match String(o.perk):
		"boost":
			n = Loc.time(float(o.v))
		"mood":
			n = Loc.num(float(o.v))
	return Loc.t("eff." + o.perk, [n])


static func _gain(p: String, text: String, ink: Color, tail := "") -> Control:
	var h := Ui.row(10)
	h.add_child(Ui.icon(p, 48) if p.length() > 1 else Ui.glyph(p, 36, ink))
	var l := Ui.label(text, 32, ink, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	if tail != "":
		h.add_child(Ui.chip("", tail, Color("e6f0d2"), ink, 26))
	return h
