class_name Population
extends RefCounted
## Who lives here, where they sleep and what they do all day.

const NAMES := ["Pyza", "Kluska", "Orzeszek", "Karmelek", "Toffi", "Chrupka", "Rodzynek", "Groszek", "Fasolka", "Biszkopt", "Pączek", "Drożdżówka", "Wafelek", "Piernik", "Sezamek", "Migdał", "Kokosek", "Cynamon", "Wanilia", "Kminek", "Szafran", "Tymianek", "Bazylka", "Mięta", "Rumianek", "Stokrotka", "Fiołek", "Jagódka", "Malinka", "Borówka", "Agrest", "Porzeczka", "Czereśnia", "Śliwka", "Gruszka", "Renetka", "Kasztanek", "Dynia", "Rzepka", "Marchewka", "Pietruszka", "Koperek", "Szczypiorek", "Bobek", "Ziarenko", "Kłosek", "Łuska", "Pestek", "Szyszka", "Puszek", "Kłębek", "Bezik", "Truflik", "Pralinka", "Nugat", "Sernik", "Makowiec", "Racuszek", "Naleśnik", "Pierożek", "Knedel", "Kopytko", "Precel", "Obwarzanek", "Rogalik", "Bajgiel", "Tosty", "Dżemik", "Miodek", "Lukier", "Kisiel", "Budyń", "Galaretka", "Landrynka", "Lizak", "Irysek", "Krówka", "Ptysiek", "Eklerka", "Andrut", "Faworek", "Kakałko", "Imbir", "Goździk", "Anyżek", "Lawenda", "Maczek", "Słonecznik", "Koniczynka", "Bławatek", "Dzwonek", "Mniszek", "Mleczyk", "Poziomka", "Morelka", "Brzoskwinka", "Figiel", "Daktylek", "Pistacja", "Kasza", "Bulgur", "Pszeniczka", "Owsianka", "Mufinka", "Karotka", "Kalafior", "Brukselka", "Groch", "Soczewka", "Ciecierzyca"]
const LITTLE := ["Okruszek", "Kropelka", "Guziczek", "Iskierka", "Ździebełko", "Kruszynka", "Niteczka", "Fistaszek", "Bąbelek", "Pchełka", "Łupinka", "Drobinka", "Ziarnko", "Puszynka", "Szczypta", "Kapselek", "Pyłek", "Kropka", "Pączuszek", "Kluseczka", "Piórko", "Listek", "Kłaczek", "Tuptuś", "Bajka", "Figa", "Bzik", "Smyk", "Trąbka", "Gałganek", "Muszelka", "Kapka", "Supełek", "Skrawek", "Chochlik", "Mgiełka", "Sprężynka", "Trybik", "Kółeczko", "Naparsteczek"]
const ACCESSORIES := [["glasses"], ["scarf"], ["bow"], ["flowerear"], ["bag"], ["scarf"], [], [], [], [], []]

var c: City
var s: CityState
var _by := {}                        # resident id -> Resident

var asked_then := 0                    # what the shelf wanted when the places were given out

func _init(city: City) -> void:
	c = city
	s = city.s


func by_id(id: int) -> Resident:
	if _by.size() != s.residents.size():
		_by.clear()
		for r in s.residents:
			_by[r.id] = r
	return _by.get(id)


func beds() -> int:
	var n := 0
	for b in s.buildings:
		if b.active():
			n += beds_in(b)
	return n


func beds_in(b: Building) -> int:
	var k := Defs.beds(b.type, b.level)
	if k == 0:
		return 0
	var extra := int(c.bon("beds"))
	return k + (extra if b.type != "acorn_house" else 0) + int(b.spec_value("beds")) + c.districts.beds(b)


## Rare coats brought hammocks, little ones sleep with their carers.
func sleepers() -> int:
	var n := 0
	for r in s.residents:
		if r.kid == 0.0 and not r.nest:
			n += 1
	return n


func free_beds() -> int:
	return beds() - sleepers()


## Beds for newcomers: a little one about to grow up goes first.
func vacant() -> int:
	return free_beds() - c.bonds.waiting()


func arrive(hero := "", coat := "") -> Resident:
	var rng := c.rng
	var r := Resident.new()
	r.id = s.next_id
	s.next_id += 1
	r.joined = s.clock
	if hero != "":
		var h: Dictionary = Defs.hero_of[hero]
		r.hero = hero
		r.name = hero
		r.fur = int(h.fur)
		r.cloth = int(h.cloth)
		r.wear = PackedStringArray(h.wear)
		r.talent = h.talent
		r.level = 5
		r.trait_id = "lucky"
	else:
		r.name = fresh_name(NAMES)
		r.fur = int(Defs.coat_of[coat].fur) if coat != "" else _fresh_fur()
		r.nest = coat != ""
		r.cloth = rng.randi() % 12
		r.wear = PackedStringArray(ACCESSORIES[rng.randi() % ACCESSORIES.size()] if coat == "" else [])
		var born := Defs.traits.filter(func(t: Dictionary) -> bool: return not t.has("raised"))
		r.trait_id = born[rng.randi() % born.size()].id
		r.talent = _wanted_talent()
	r.favourite = _taste()
	s.residents.append(r)
	c.coats.met(r)
	s.bump("arrived")
	house_all()
	auto_assign()
	c.touch()
	if coat != "":
		return r                         # Coats tells the story
	c.emit_event("resident", {id = r.id})
	if hero != "" or s.residents.size() <= 6 or s.residents.size() % 10 == 0:
		c.stories.note("hero" if hero != "" else ("crowd" if s.residents.size() % 10 == 0 else "arrived"), [r.name, s.residents.size()])
	return r


func _taste() -> String:
	return ["buns", "jam", "cakes", "pralines"][c.rng.randi() % 4]


func fresh_name(from: Array) -> String:
	var taken := {}
	for o in s.residents:
		taken[o.name] = true
	var n: String = from[c.rng.randi() % from.size()]
	for i in 60:
		if not taken.has(n):
			return n
		n = from[c.rng.randi() % from.size()]
	var k := 2
	while taken.has("%s %s" % [n, "I".repeat(k)]):
		k += 1
	return "%s %s" % [n, "I".repeat(k)]


## A little one found by two inseparable friends: the coat of one with patches of the other.
func little(a: Resident, b: Resident) -> Resident:
	var r := Resident.new()
	r.id = s.next_id
	s.next_id += 1
	r.joined = s.clock
	r.kid = c.now
	r.carers = [a.id, b.id]
	r.name = fresh_name(LITTLE)
	var flip := c.rng.randf() < 0.5
	var one := a if flip else b
	var two := b if flip else a
	r.fur = one.fur
	r.mix = 0 if two.fur == one.fur else two.fur + 1
	r.cloth = c.rng.randi() % 12
	r.trait_id = "curious"
	r.talent = ""
	r.favourite = one.favourite
	r.home = a.home if a.home else b.home
	s.residents.append(r)
	return r


## Any name a player likes, up to sixteen letters.
func rename(r: Resident, text: String) -> bool:
	var n := " ".join(text.strip_edges().split(" ", false)).left(16).strip_edges()
	if n == "" or r.hero != "":
		return false
	r.name = n
	c.emit_event("renamed", {id = r.id})
	return true


## Neighbours should look different, so rare coats are preferred over ones already in town.
func _fresh_fur() -> int:
	var count := PackedInt32Array()
	count.resize(14)
	for r in s.residents:
		if r.fur < 14:
			count[r.fur] += 1
	var best := 0
	var score := INF
	for i in 14:
		var v := count[i] + c.rng.randf() * 1.6
		if v < score:
			score = v
			best = i
	return best


func _wanted_talent() -> String:
	if c.rng.randf() < 0.6:
		var pool: Array[String] = []
		for b in s.buildings:
			if b.def.has("talent") and b.active():
				pool.append(b.def.talent)
		if pool.size() > 0:
			return pool[c.rng.randi() % pool.size()]
	return Defs.TALENTS[c.rng.randi() % Defs.TALENTS.size()]


func house_all() -> void:
	var room := {}
	for b in s.buildings:
		var k := beds_in(b) if b.active() else 0
		if k > 0:
			room[b.id] = k
	for r in s.residents:
		if r.kid > 0.0 or r.nest:
			continue
		if room.get(r.home, 0) > 0:
			room[r.home] -= 1
		else:
			r.home = 0
	for r in s.residents:
		if r.kid > 0.0 or r.nest:
			_squeeze_in(r)
		elif r.home == 0:
			var pick := 0
			var best := -1.0
			for id: int in room:
				if room[id] > 0:
					var v := float(c.by_id[id].def.comfort) + c.rng.randf()
					if v > best:
						best = v
						pick = id
			if pick:
				r.home = pick
				room[pick] -= 1


## Those who need no bed: little ones stay with a carer, hammocks hang where it is nicest.
func _squeeze_in(r: Resident) -> void:
	for id: int in r.carers:
		var p := by_id(id)
		if r.kid > 0.0 and p and p.home:
			r.home = p.home
			return
	if c.by_id.has(r.home) and (c.by_id[r.home] as Building).active() and c.by_id[r.home].def.has("homes"):
		return
	r.home = 0
	var best := -1.0
	for b in s.buildings:
		if b.def.has("homes") and b.active() and float(b.def.comfort) + fposmod(r.id * 0.37, 0.9) > best:
			best = float(b.def.comfort) + fposmod(r.id * 0.37, 0.9)
			r.home = b.id


## Puts every hamster that was not placed by hand where the town gains the most right now.
func auto_assign() -> void:
	var n := Defs.goods.size()
	c.shelf.sort_out()
	asked_then = c.shelf.asked.hash()
	var supply := PackedFloat64Array()
	var demand := PackedFloat64Array()
	supply.resize(n)
	demand.resize(n)
	var open := {}
	var staff := {}
	for b in s.buildings:
		b.workers.clear()
		if b.active() and not b.paused and b.slots() > 0:
			open[b.id] = b.slots()
	var pool: Array[Resident] = []
	for r in s.residents:
		if r.kid > 0.0:
			r.job = 0
			continue
		if r.pinned and open.get(r.job, 0) > 0:
			var b := c.by_id[r.job] as Building
			b.workers.append(r.id)
			open[r.job] -= 1
			_flow(b, r.efficiency(b.def.talent), supply, demand)
			staff[r.id] = true
		else:
			if r.pinned and not (c.by_id.has(r.job) and (c.by_id[r.job] as Building).paused):
				r.pinned = false
			pool.append(r)
	var market_cap := 0.0
	for b in s.buildings:
		if b.def.has("sell"):
			market_cap += (float(b.def.sell) * b.workers.size() + float(b.def.self)) * Defs.level_mult(b.level) * (1.0 + b.spec_value("throughput"))
	var makers := {}                    # good -> workshops that make it
	for id: int in open:
		var d := (c.by_id[id] as Building).def
		if d.has("out"):
			makers.get_or_add(Defs.good_index[d.out.keys()[0]], []).append(id)
	var worth := {}                     # building id -> value of one more worker there
	var mate := {}                      # building id -> the one before it in the chain, if both have to start
	var wanted := {}                    # talent -> free places asking for it
	for id: int in open:
		if open[id] > 0:
			var b := c.by_id[id] as Building
			_rate(b, supply, demand, market_cap, makers, open, worth, mate)
			wanted[b.def.talent] = wanted.get(b.def.talent, 0) + open[id]
	var next := 0
	var skill := {}
	for r in pool:
		skill[r.id] = r.efficiency("")
	while pool.size() > 0:
		var best: Building = null
		var top := 0.0
		if pool.size() == 1 and next == 0 and mate.size() > 0:
			# nobody left to start a chain with
			for id: int in mate:
				if worth.has(id):
					worth[id] = _worth(c.by_id[id], supply, demand, market_cap)
			mate.clear()
		if next > 0 and worth.has(next):
			best = c.by_id[next]
			next = 0
		else:
			for id: int in worth:
				if worth[id] > top:
					top = worth[id]
					best = c.by_id[id]
			if best:
				next = mate.get(best.id, 0)
		if best == null:
			break
		var who := _pick(best, pool, wanted, skill)
		pool.erase(who)
		who.job = best.id
		best.workers.append(who.id)
		open[best.id] -= 1
		wanted[best.def.talent] -= 1
		var e := who.efficiency(best.def.talent)
		if best.def.has("sell"):
			market_cap += float(best.def.sell) * Defs.level_mult(best.level) * e * (1.0 + best.spec_value("throughput"))
		else:
			_flow(best, e, supply, demand)
		if open[best.id] <= 0:
			worth.erase(best.id)
		# only stalls and places sharing a good with this one see a different world now
		for id: int in worth:
			var b := c.by_id[id] as Building
			if id == best.id or b.def.has("sell") or _shares(b.def, best.def):
				_rate(b, supply, demand, market_cap, makers, open, worth, mate)
	for r in pool:
		r.job = 0
		r.pinned = false


## Notes what one more worker is worth at a place. A workshop without anything to work on may still be the best
## place of all, together with somebody who makes its material: then both are judged as a pair.
func _rate(b: Building, supply: PackedFloat64Array, demand: PackedFloat64Array, market_cap: float, makers: Dictionary, open: Dictionary, worth: Dictionary, mate: Dictionary) -> void:
	worth[b.id] = _worth(b, supply, demand, market_cap)
	mate.erase(b.id)
	var d := b.def
	if not d.has("in"):
		return
	var unit := _unit(b)
	var short := -1
	for g: String in d["in"]:
		var i: int = Defs.good_index[g]
		if _fed(b, i, unit * b.needs(g), supply, demand) < 0.5:
			if short >= 0:
				return                         # two things are missing, that is more than a pair can do
			short = i
	if short < 0:
		return
	var o: int = Defs.good_index[d.out.keys()[0]]
	var margin := c.eco.price[o]
	for g: String in d["in"]:
		margin -= c.eco.price[Defs.good_index[g]] * b.needs(g)
	var need := unit * b.needs(Defs.goods[short].id)
	var sink := 2.6 if demand[o] > supply[o] * 1.02 or (c.shelf.asked.has(o) and c.shelf.urgent(o, supply[o] - demand[o])) else 0.8
	for id: int in makers.get(short, []):
		if open.get(id, 0) <= 0:
			continue
		var p := c.by_id[id] as Building
		var made := _unit(p)
		var gain := c.eco.price[short]
		var fine := true
		for g: String in p.def.get("in", {}):
			gain -= c.eco.price[Defs.good_index[g]] * p.needs(g)
			fine = fine and _fed(p, Defs.good_index[g], made * p.needs(g), supply, demand) >= 0.5
		if not fine:
			continue
		var part := minf(made / need, 1.0)
		var v := (unit * part * maxf(margin, 0.1) * sink + need * part * maxf(gain, 0.1)) * 0.5
		v *= 3.0 if b.prio > 0 else (0.25 if b.prio < 0 else 1.0)
		if v > worth[b.id]:
			worth[b.id] = v
			mate[b.id] = id


func _unit(b: Building) -> float:
	return float(b.def.rate) * Defs.level_mult(b.level) * b.logistics * (1.0 + b.neighbours) * (1.0 + b.spec_value("rate") + b.spec_value("near"))


## How much of its material a workshop would get, 0..1.
func _fed(_b: Building, i: int, need: float, supply: PackedFloat64Array, demand: PackedFloat64Array) -> float:
	return clampf((supply[i] - demand[i] + maxf(s.stock[i] - c.eco.hold[i], 0.0) / 40.0) / need, 0.0, 1.0)


func _worth(b: Building, supply: PackedFloat64Array, demand: PackedFloat64Array, market_cap: float) -> float:
	return _score(b, supply, demand, market_cap) * (3.0 if b.prio > 0 else (0.25 if b.prio < 0 else 1.0))


static func _shares(a: Dictionary, b: Dictionary) -> bool:
	for x: Dictionary in [a.get("out", {}), a.get("in", {})]:
		for y: Dictionary in [b.get("out", {}), b.get("in", {})]:
			for g: String in x:
				if y.has(g):
					return true
	return false


func _flow(b: Building, e: float, supply: PackedFloat64Array, demand: PackedFloat64Array) -> void:
	if not b.def.has("out"):
		return
	var unit := float(b.def.rate) * Defs.level_mult(b.level) * e * (1.0 + b.spec_value("rate") + b.spec_value("near"))
	for g: String in b.def.out:
		supply[Defs.good_index[g]] += unit
	for g: String in b.def.get("in", {}):
		demand[Defs.good_index[g]] += unit * b.needs(g)


func _score(b: Building, supply: PackedFloat64Array, demand: PackedFloat64Array, market_cap: float) -> float:
	var d := b.def
	if d.has("sell"):
		var units := 0.0
		var value := 0.0
		for g in supply.size():
			var x := maxf(supply[g] - demand[g], 0.0)
			units += x
			value += x * c.eco.price[g]
		if units <= market_cap:
			return 0.5
		return value / maxf(units, 0.01) * float(d.sell) * Defs.level_mult(b.level) * (1.0 + b.spec_value("throughput")) * 0.8
	if d.has("idea"):
		return 7.0 * pow(1.17, s.level) / (1.0 + b.workers.size())
	var unit := _unit(b)
	var o: int = Defs.good_index[d.out.keys()[0]]
	var margin := c.eco.price[o]
	var fed := 1.0
	for g: String in d.get("in", {}):
		var i: int = Defs.good_index[g]
		var q := b.needs(g)
		margin -= c.eco.price[i] * q
		fed = minf(fed, _fed(b, i, unit * q, supply, demand))
	var sink := 0.8
	var cat: String = Defs.goods[o].cat
	if demand[o] > supply[o] * 1.02:
		sink = 2.6
	elif cat != "product":
		var fill := s.stock[o] / c.eco.cap
		sink = 0.8 if fill < 0.9 else 0.3
		if Defs.goods[o].id in City.MATERIALS and fill < 0.45 and b.workers.is_empty():
			sink = 4.0 if fill < 0.2 else 2.4
	# somebody is waiting for exactly this: one hamster starts at once, more come if it is worth it
	if c.shelf.asked.has(o) and b.prio >= 0:
		if supply[o] <= 0.0:
			return 1e6
		sink = maxf(sink, 2.6 if c.shelf.urgent(o, supply[o] - demand[o]) else 1.0)
	return unit * maxf(margin, 0.1) * fed * sink / (1.0 + 0.08 * b.workers.size())


func _pick(b: Building, pool: Array[Resident], wanted: Dictionary, skill: Dictionary) -> Resident:
	var best := pool[0]
	var top := -INF
	var t: String = b.def.talent
	var pull := {}                      # friends of those who work here already
	for id in b.workers:
		for f: int in c.bonds.friends(id):
			pull[f] = pull.get(f, 0.0) + (0.2 if c.bonds.best(id, f) else 0.12)
	for r in pool:
		var v: float = skill[r.id] + pull.get(r.id, 0.0)
		if r.job == b.id:
			v += 0.45
		if r.hero != "" and Defs.hero_of[r.hero].work == b.type:
			v += 3.0
		if r.talent == t:
			v += 0.25
		elif wanted.get(r.talent, 0) > 0:
			v -= 0.35
		if v > top:
			top = v
			best = r
	return best


## Player picks a job by hand. Swaps with the last worker when the place is full.
func assign(r: Resident, b: Building) -> void:
	if r.kid > 0.0:
		return
	r.job = b.id if b else 0
	r.pinned = b != null
	if b and b.workers.size() >= b.slots() and not b.workers.has(r.id):
		for id in b.workers:
			var o := by_id(id)
			if o and not (o.pinned and b.workers.size() > 1 and id != b.workers[-1]):
				o.pinned = false
				o.job = 0
				break
	auto_assign()
	c.touch()
	c.emit_event("jobs", {})


static func xp_need(level: int) -> float:
	return 22.0 * pow(1.85, level - 1)


func work(minutes: float) -> void:
	var gain := minutes * (1.0 + c.bon("learn"))
	var up := false
	for r in s.residents:
		if r.job == 0 or r.level >= 10 or r.kid > 0.0:
			continue
		var tr: Dictionary = Defs.trait_of.get(r.trait_id, {})
		var h: Building = c.by_id.get(r.home)
		r.xp += gain * (1.0 + (float(tr.value) if tr.get("effect", "") == "learn" else 0.0) + (h.spec_value("learn") if h else 0.0) + (0.25 if r.raised else 0.0))
		while r.level < 10 and r.xp >= xp_need(r.level):
			r.xp -= xp_need(r.level)
			r.level += 1
			up = true
			if r.level == 5 or r.level == 10:
				c.emit_event("skilled", {id = r.id, level = r.level})
				c.stories.note("master" if r.level == 10 else "skilled", [r.name, r.talent])
	if up:
		c.dirty_rates = true


func hero_ready(h: Dictionary) -> bool:
	return c.progress.count_for(h.when) >= int(h.when.n)
