extends Node
## Autoload `Loc`: texts from data/text/*.json ({key: [pl, en]}), number and time formats, plural forms.
## Placeholders: {0} inserts an argument, {0:one|few|many} picks the plural form that fits argument 0.

signal changed

const LANGS := ["pl", "en"]
const DIR := "res://data/text/"

var lang := "pl"
var _col := 0
var _text := {}
var _forms := RegEx.new()


func _enter_tree() -> void:
	_forms.compile("\\{(\\d):([^}]*)\\}")
	for f: String in ["names", "ui", "guests", "people"]:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + f + ".json"))
		assert(d is Dictionary, "Broken text file " + f)
		_text.merge(d)


func set_lang(l: String) -> void:
	var c := maxi(LANGS.find(l), 0)
	if c == _col and lang == LANGS[c]:
		return
	_col = c
	lang = LANGS[c]
	changed.emit()


func has(key: String) -> bool:
	return _text.has(key)


## Text for a key, {0} {1} … replaced by the arguments. Unknown keys show themselves so gaps are easy to spot.
func t(key: String, args: Array = []) -> String:
	var v: Variant = _text.get(key)
	if v == null:
		return key
	var s := String(v[_col] if v[_col] != "" else v[0])
	if s.contains(":") and args.size() > 0:
		for m in _forms.search_all(s):
			var i := int(m.get_string(1))
			if i < args.size():
				s = s.replace(m.get_string(), _form(m.get_string(2).split("|"), args[i]))
	for i in args.size():
		s = s.replace("{%d}" % i, str(args[i]))
	return s


## Counted noun: the entry holds "one|few|many" forms.
func n(key: String, count: int) -> String:
	return "%s %s" % [num(count), _form(t(key).split("|"), count)]


## Numbers may arrive formatted ("12 345"); shortened ones ("1,2 mln") always take the last form.
func _form(f: PackedStringArray, v: Variant) -> String:
	var raw := str(v).replace("\u202f", "").replace(" ", "")
	var i := 2
	if raw.is_valid_int():
		var c := absi(int(raw))
		if lang == "pl":
			i = 0 if c == 1 else (1 if c % 10 >= 2 and c % 10 <= 4 and (c % 100 < 12 or c % 100 > 14) else 2)
		else:
			i = 0 if c == 1 else 1
	return f[mini(i, f.size() - 1)]


## 950 · 12 345 · 1,25 mln
func num(v: float) -> String:
	var neg := v < 0.0
	v = absf(v)
	var s := ""
	if v < 100000.0:
		var k := int(floorf(v + 0.0001))
		s = str(k)
		if k >= 1000:
			s = s.insert(s.length() - 3, "\u202f")
	else:
		var u := 0
		while v >= 999.5 and u < 5:
			v /= 1000.0
			u += 1
		s = dec(v, 2 if v < 9.995 else (1 if v < 99.95 else 0)) + ("\u202f" + ["", "tys.", "mln", "mld", "bln", "bld"][u] if lang == "pl" else ["", "K", "M", "B", "T", "Q"][u])
	return ("−" if neg else "") + s


## Decimal number with the local separator, trailing zeros cut.
func dec(v: float, digits := 1) -> String:
	var s := String.num(v, digits)
	if s.contains("."):
		s = s.rstrip("0").rstrip(".")
	return s.replace(".", ",") if lang == "pl" else s


func rate(v: float) -> String:
	return dec(v, 1) if v < 20.0 else num(roundf(v))


func pct(v: float) -> String:
	return "%d%%" % roundi(v * 100.0)


## 45 s · 12 min · 3 godz. 20 min
func time(sec: float) -> String:
	var s := maxi(ceili(sec), 0)
	if s < 60:
		return "%d s" % s
	if s < 600 and s % 60 != 0:
		return "%d min %d s" % [s / 60, s % 60]
	if s < 3600:
		return "%d min" % ceili(s / 60.0)
	var h := s / 3600
	var m := (s % 3600) / 60
	var hs := "godz." if lang == "pl" else "h"
	if h >= 24:
		return n("unit.days", h / 24) + (" %d %s" % [h % 24, hs] if h % 24 else "")
	return "%d %s" % [h, hs] + (" %d min" % m if m else "")


## Short form for tight places: 45 s, 12 min, 3:20
func clock(sec: float) -> String:
	var s := maxi(ceili(sec), 0)
	if s < 3600:
		return "%d:%02d" % [s / 60, s % 60]
	return "%d:%02d:%02d" % [s / 3600, (s % 3600) / 60, s % 60]
