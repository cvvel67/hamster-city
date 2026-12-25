extends Sheet
## The engine and the libraries inside it ask to be named together with their licence.


func prepare() -> void:
	title = Loc.t("opt.licenses")
	share = 0.86


func build() -> void:
	body.add_child(Ui.para(Loc.t("licenses.d"), 34))
	body.add_child(_print(Engine.get_license_text(), 26))
	section(Loc.t("licenses.parts"))
	var out := PackedStringArray()
	for c: Dictionary in Engine.get_copyright_info():
		var by := {}
		var kinds := {}
		for p: Dictionary in c.parts:
			for w: String in p.copyright:
				by[w] = true
			kinds[p.license] = true
		out.append("%s (%s)\n%s" % [c.name, ", ".join(PackedStringArray(kinds.keys())), "\n".join(PackedStringArray(by.keys()))])
	body.add_child(_print("\n\n".join(out), 24))


## Names from all over the world: a sign our own font does not know is left out.
func _print(t: String, size: int) -> Label:
	var s := ""
	for ch in t:
		s += ch if ch == "\n" or Ui.medium.has_char(ch.unicode_at(0)) else ""
	return Ui.para(s, size)
