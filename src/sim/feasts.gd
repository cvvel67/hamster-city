class_name Feasts
extends RefCounted
## One feast for every season, held around the old gramophone. The town prepares it in three steps from
## goods it really makes, the player picks how it looks, and then everybody dances. Whatever is not
## finished waits until the season comes round again; nothing is ever lost.

const STEPS := 3
const LOOKS := 3
const FROM := 7                       # bloom level at which the square can be built
const SHARE_GROW := 0.15              # each further year asks for a little more…
const SHARE_MOST := 2.4
const WORK := 20.0                    # …but never for more than the town makes in so many minutes
const SEEDS_GROW := 0.6
const SEEDS_MOST := 8.0
const ACORNS := 3

var c: City
var s: CityState


func _init(city: City) -> void:
	c = city
	s = city.s
	for f: Dictionary in Defs.feasts:
		if not s.feasts.has(f.id):
			s.feasts[f.id] = {step = 0, left = 0.0, look = -1, n = 0, day = -1, prices = [], tried = {}}


# --- where things stand ----------------------------------------------------------------------------

## State of the feast that belongs to the present season (or to a given one).
func at(season := "") -> Dictionary:
	return s.feasts[season if season != "" else c.season]


func plan() -> Dictionary:
	return Defs.feast_of[c.season]


func square() -> Building:
	return c.first("square")


## Finished steps, 0 to 3.
func step() -> int:
	return int(at().step)


func working() -> bool:
	return float(at().left) > 0.0


## Has this season's feast been danced already?
func held() -> bool:
	return int(at().day) == c.day


func ready() -> bool:
	return step() >= STEPS and not held() and square() != null


func look() -> int:
	return maxi(int(at().look), 0)


## Years already danced through in one season.
func years(season := "") -> int:
	return int(at(season).n)


## All feasts so far.
func total() -> int:
	var k := 0
	for f: Dictionary in Defs.feasts:
		k += int(s.feasts[f.id].n)
	return k


## Different ornaments tried so far, twelve at most.
func looks() -> int:
	var k := 0
	for f: Dictionary in Defs.feasts:
		k += s.feasts[f.id].tried.size()
	return k


func tomorrow() -> String:
	return Defs.SEASON_ORDER[(Defs.SEASON_ORDER.find(c.season) + 1) % 4]


## Days until a season begins, 0 while it lasts.
func days_until(season: String) -> int:
	return posmod(Defs.SEASON_ORDER.find(season) - Defs.SEASON_ORDER.find(c.season), 4)


## A new day has begun: feasts already danced start over with an empty square, unfinished ones wait.
func turn() -> void:
	for f: Dictionary in Defs.feasts:
		var e: Dictionary = s.feasts[f.id]
		if int(e.day) >= 0 and int(e.day) != c.day and int(e.step) >= STEPS:
			e.merge({step = 0, left = 0.0, look = -1, prices = []}, true)


# --- preparations ----------------------------------------------------------------------------------

## What the next step costs. The price is worked out once, when it is first asked for, from goods the
## town makes at that moment; it is only worked out again when the stores have become too small for it.
func price() -> Dictionary:
	return {} if held() else _settle(c.season)


func _settle(season: String) -> Dictionary:
	var e := at(season)
	var k := int(e.step)
	if k >= STEPS:
		return {}
	while e.prices.size() <= k:
		e.prices.append({})
	var p: Dictionary = e.prices[k]
	if p.is_empty() or p.keys().any(func(g: String) -> bool: return Defs.good_index.has(g) and float(p[g]) > c.eco.cap):
		e.prices[k] = _price(Defs.feast_of[season].steps[k], int(e.n))
	return e.prices[k]


func _price(d: Dictionary, n: int) -> Dictionary:
	var out := {seeds = Defs.nice(maxf(c.eco.income * float(d.minutes) * minf(1.0 + SEEDS_GROW * n, SEEDS_MOST), 300.0))}
	var can := c.trade.producible()
	for w: Array in d.wants:
		var list: Array = w[0].filter(func(g: String) -> bool: return can.has(Defs.gi(g)))
		var id: String = list[0] if list.size() > 0 else w[0][-1]
		var most := maxf(minf(c.eco.cap * float(w[1]), can.get(Defs.gi(id), 0.0) * WORK), c.eco.cap * 0.03)
		var amount := maxf(roundf(most * minf(1.0 + SHARE_GROW * n, SHARE_MOST) / 5.0) * 5.0, 5.0)
		out[id] = minf(out.get(id, 0.0) + amount, floorf(c.eco.cap * 0.9))
	return out


## Goods the town saves up for the next step, after the dance already for the feast of tomorrow. Asked for
## while the rates are being worked out, so it only looks at a price that is already settled.
func wanted() -> Dictionary:
	var out := {}
	var e := at(tomorrow() if held() else c.season)
	var k := int(e.step)
	if square() == null or float(e.left) > 0.0 or k >= STEPS or e.prices.size() <= k:
		return out
	var p: Dictionary = e.prices[k]
	for g: String in p:
		if Defs.good_index.has(g):
			out[g] = float(p[g])
	return out


## "", "square", "held", "busy", "ready" or "cost"
func why_not() -> String:
	if square() == null:
		return "square"
	if held():
		return "held"
	if working():
		return "busy"
	if step() >= STEPS:
		return "ready"
	return "" if c.has(price()) else "cost"


## Pays for the next step and lets the neighbours work on it. The second one needs a chosen look.
func prepare(pick := 0) -> bool:
	if why_not() != "" or pick < 0 or pick >= LOOKS or not c.pay(price()):
		return false
	var e := at()
	if step() == 1:
		e.look = pick
	e.left = float(plan().steps[step()].time)
	c.dirty_rates = true
	c.emit_event("feast_work", {season = c.season, step = step()})
	return true


## Work goes on in the season it belongs to; the clock may run far ahead while nobody watches.
func tick(sec: float) -> void:
	var e := at()
	if float(e.left) <= 0.0:
		var next := tomorrow() if held() else c.season
		var f := at(next)
		if int(f.step) < STEPS and f.prices.size() <= int(f.step) and square() != null and not c.dirty_rates:
			_settle(next)
			c.dirty_rates = true
		return
	e.left = float(e.left) - sec
	if e.left > 0.0:
		return
	e.left = 0.0
	e.step = step() + 1
	c.dirty_rates = true
	c.emit_event("feast_step", {season = c.season, step = step()})
	c.progress.add_xp(10.0 + s.level * 3.0)


## Everybody dances. The reward is settled at once, the picture may take its time.
func party() -> Dictionary:
	if not ready():
		return {}
	var e := at()
	e.day = c.day
	e.n = int(e.n) + 1
	e.tried[str(look())] = true
	s.bump("feasts")
	var got := {season = c.season, look = look(), n = int(e.n), acorns = ACORNS}
	var gifts: Array = plan().decor
	if int(e.n) <= gifts.size():
		got.decor = gifts[int(e.n) - 1]
		s.guests.free[got.decor] = int(s.guests.free.get(got.decor, 0)) + 1
	else:
		got.acorns += 2
		got.ideas = roundf((3.0 + s.level * 0.8) * 8.0)
		s.ideas += got.ideas
	s.acorns += got.acorns
	got.xp = 40.0 + s.level * 12.0
	c.stories.note("feast", [c.season, int(e.n)])
	c.update_mood()
	c.touch()
	c.emit_event("feast", got)
	c.progress.add_xp(got.xp)
	return got


# --- what it does to the town ------------------------------------------------------------------------

## A town that dances works better: the gift of the season counts twice until the day is over.
func glow() -> float:
	return 2.0 if held() else 1.0


func mood() -> float:
	return 10.0 if held() else 2.0 * step()


## The three decorations of a season are won one after the other.
func won(d: Dictionary) -> bool:
	return years(d.feast) > (Defs.feast_of[d.feast].decor as Array).find(d.id)
