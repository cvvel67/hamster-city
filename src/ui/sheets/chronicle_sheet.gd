extends Sheet
## The town diary, written by the town itself.

const PICS := {"founded": "clock", "first": "hammer", "grown": "hammer", "bloom": "star", "region": "map", "set": "gift", "festyn": "trophy", "arrived": "gear_c_sack", "crowd": "gear_flower", "hero": "gear_crown", "skilled": "star", "master": "trophy", "wish_good": "heart", "wish_decor": "heart", "wish_job": "heart", "balloon": "v_balloon", "moment": "i_photo", "postcard": "mail", "friends": "i_friends", "best": "i_friends", "kid": "i_kid", "wish_kid": "i_kid", "wish_friend": "i_friends", "grown_up": "sprout", "rare": "i_rare"}


func prepare() -> void:
	title = Loc.t("sheet.chronicle")
	pic = "book"
	share = 0.70


func build() -> void:
	var list := city.s.chronicle.duplicate()
	list.reverse()
	var day := -1
	for e: Dictionary in list.slice(0, 60):
		if int(e.day) != day:
			day = int(e.day)
			section(Loc.t("chron.day", [maxi(day, 1)]))
		var h := Ui.row(18, [Ui.icon(_pic(e), 74), Ui.para(line(e), 34, Ui.INK)])
		body.add_child(h)


func _pic(e: Dictionary) -> String:
	match String(e.k):
		"first":
			return Ui.building_icon(e.a[0])
		"grown", "stage":
			return Ui.building_icon(e.a[0], int(e.a[1]))
		"star":
			return Ui.building_icon("observatory", 3)
		"region":
			return "r_" + e.a[0]
		"gate", "district":
			return "sign_" + e.a[1]
		"feast":
			return "feast_%s_a" % e.a[0]
		"guest", "friend":
			return "guest_" + e.a[0]
		"wish_wear":
			return "wear_" + e.a[1]
		"toy":
			return "tin_" + e.a[0]
		"statue":
			return "decor_statue"
	return PICS.get(e.k, "star")


static func line(e: Dictionary) -> String:
	var a: Array = e.a.duplicate()
	match String(e.k):
		"first":
			a[0] = Loc.t("b." + a[0])
		"grown", "stage":
			a[0] = Loc.t("b." + a[0])
		"star":
			a[0] = Loc.t("star." + a[0])
		"region":
			a[0] = Loc.t("reg." + a[0])
		"gate", "district":
			a = [Loc.t("reg." + a[0]), Loc.t("gate." + a[1]).to_lower() if Loc.lang == "pl" else Loc.t("gate." + a[1])]
		"feast":
			a[0] = Loc.t("feast." + a[0])
		"set":
			a[0] = Loc.t("set." + a[0])
		"moment":
			a[0] = Loc.t("m." + a[0])
		"hero":
			a[0] = Loc.t("h." + a[0])
		"guest":
			a = [Loc.t("guest." + a[0]), Loc.t("guest.%s.c%d.t" % [a[0], int(a[1]) + 1])]
		"friend":
			a[0] = Loc.t("guest." + a[0])
		"skilled", "master":
			a[0] = Loc.t("h." + a[0]) if Defs.hero_of.has(a[0]) else a[0]
			a[1] = Loc.t("talent." + a[1]).to_lower() if a[1] != "" else ""
		"wish_good":
			a[1] = Loc.t("g." + a[1]).to_lower()
		"wish_decor":
			a[1] = Loc.t("d." + a[1]).to_lower()
		"wish_job", "grown_up":
			a[1] = Loc.t("talent." + a[1]).to_lower()
		"wish_wear":
			a[1] = Loc.t("wear." + a[1]).to_lower()
		"rare":
			a[1] = Loc.t("coat." + a[1]).to_lower()
		"toy":
			a[0] = Loc.t("toy." + a[0])
		"statue":
			a[1] = Loc.t("statue." + a[1]).to_lower()
		"friends", "best", "wish_friend":
			for i in 2:
				a[i] = Loc.t("h." + a[i]) if Defs.hero_of.has(a[i]) else a[i]
	return Loc.t("chron." + e.k, a)
