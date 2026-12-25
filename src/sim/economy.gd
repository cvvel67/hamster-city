class_name Economy
extends RefCounted
## Fluid production model. Every good is a tank between 0 and its cap; workshops are pipes.
## `solve` finds the steady flow for the present tank states, `advance` jumps from one tank event
## (empty, full, market threshold) to the next. The same code runs live ticks and an 8 h absence.

const BAND := 0.004                 # share of the cap treated as "exactly at the threshold"
const PASSES := 7

class Pipe:
	var b: Building
	var ins := PackedInt32Array()
	var qty := PackedFloat32Array()
	var out := -1
	var full := 0.0                  # batches per minute with staff, before supply limits
	var use := 0.0

var s: CityState
var n := 0
var cap := 100.0
var pipes: Array[Pipe] = []
var market_rate := 0.0              # units per minute all stalls can sell
var price := PackedFloat64Array()   # seeds per unit
var order := PackedInt32Array()     # market priority, best price first
var keep := PackedFloat64Array()    # share of the cap the market leaves alone
var hold := PackedFloat64Array()    # units on the shelf that workshops do not touch
var food_want := 0.0                # units per minute
var foods := PackedInt32Array()
var rent := 0.0
var idea_rate := 0.0

# results of the last solve, units per minute
var made := PackedFloat64Array()
var used := PackedFloat64Array()
var eaten := PackedFloat64Array()
var sold := PackedFloat64Array()
var income := 0.0
var market_use := 0.0
var solves := 0

var _lin := PackedFloat64Array()
var _lout := PackedFloat64Array()
var _dfull := PackedFloat64Array()
var _sfull := PackedFloat64Array()


func _init(state: CityState) -> void:
	s = state
	n = Defs.goods.size()
	for a: PackedFloat64Array in [price, keep, made, used, eaten, sold, _lin, _lout, _dfull, _sfull]:
		pass
	price.resize(n)
	keep.resize(n)
	hold.resize(n)
	made.resize(n)
	used.resize(n)
	eaten.resize(n)
	sold.resize(n)
	_lin.resize(n)
	_lout.resize(n)
	_dfull.resize(n)
	_sfull.resize(n)
	for i in n:
		price[i] = Defs.goods[i].value
		keep[i] = Defs.goods[i].keep
		if float(Defs.goods[i].food) > 0.0:
			foods.append(i)


func set_prices(p: PackedFloat64Array) -> void:
	price = p
	var idx := range(n)
	idx.sort_custom(func(a: int, b: int) -> bool: return price[a] > price[b])
	order = PackedInt32Array(idx)


func keep_level(i: int) -> float:
	match s.modes[i]:
		1:
			return INF
		2:
			return 0.0
	return keep[i] * cap


func solve() -> void:
	solves += 1
	var band := BAND * cap
	var stock := s.stock
	_lin.fill(1.0)
	_lout.fill(1.0)
	var want_each := food_want / maxf(foods.size(), 1.0)
	for pass_i in PASSES:
		made.fill(0.0)
		used.fill(0.0)
		_dfull.fill(0.0)
		_sfull.fill(0.0)
		for p in pipes:
			var o := _lout[p.out]
			var f := o
			var worst := 1.0
			for g in p.ins:
				worst = minf(worst, _lin[g])
			f = minf(f, worst)
			p.use = f
			made[p.out] += p.full * f
			_sfull[p.out] += p.full * worst
			for k in p.ins.size():
				var g := p.ins[k]
				used[g] += p.full * f * p.qty[k]
				var other := o
				for g2 in p.ins:
					if g2 != g:
						other = minf(other, _lin[g2])
				_dfull[g] += p.full * other * p.qty[k]
		# residents nibble what is there
		eaten.fill(0.0)
		for g in foods:
			eaten[g] = want_each if stock[g] > band else minf(want_each, maxf(made[g] - used[g], 0.0))
		# stalls sell the most valuable goods first
		var left := market_rate
		sold.fill(0.0)
		for g in order:
			if left <= 0.0:
				break
			var k := keep_level(g)
			var over := stock[g] - k
			var q := 0.0
			if over > band:
				q = left
			elif over >= -band:
				q = minf(left, maxf(made[g] - used[g] - eaten[g], 0.0))
			sold[g] = q
			left -= q
		market_use = 1.0 - left / market_rate if market_rate > 0.0 else 0.0
		for g in n:
			if stock[g] > hold[g] + band:
				_lin[g] = 1.0
			else:
				# below the shelf mark a part of what is made goes past the workshops
				var part := 1.0 - Shelf.SAVE if stock[g] < hold[g] - band else 1.0
				_lin[g] = clampf(made[g] * part / _dfull[g], 0.0, 1.0) if _dfull[g] > 1e-9 else 1.0
			if stock[g] >= cap - band and _sfull[g] > 1e-9:
				_lout[g] = clampf((used[g] + eaten[g] + sold[g]) / _sfull[g], 0.0, 1.0)
			else:
				_lout[g] = 1.0
	income = rent
	for g in n:
		income += sold[g] * price[g]


func net(g: int) -> float:
	return made[g] - used[g] - eaten[g] - sold[g]


## Runs `minutes` of city time. `sink` receives totals (made/sold/eaten per good, seeds, ideas, busy time).
func advance(minutes: float, sink: Dictionary = {}) -> void:
	var left := minutes
	var min_step := minutes / 160.0
	var band := BAND * cap
	var guard := 0
	while left > 1e-9 and guard < 400:
		guard += 1
		solve()
		var step := left
		for g in n:
			var v := net(g)
			if absf(v) < 1e-7:
				continue
			var x := s.stock[g]
			for mark: float in [0.0, hold[g], keep_level(g), cap]:
				if v > 0.0 and x < mark - band and mark < INF:
					step = minf(step, (mark - x) / v)
				elif v < 0.0 and x > mark + band:
					step = minf(step, (x - mark) / -v)
		step = minf(maxf(step, min_step), left)
		for g in n:
			s.stock[g] = clampf(s.stock[g] + net(g) * step, 0.0, maxf(cap, s.stock[g]))
		s.seeds += income * step
		s.ideas += idea_rate * step
		_account(sink, step)
		left -= step
	if guard >= 400:
		push_warning("Economy: too many steps")


func _account(sink: Dictionary, step: float) -> void:
	for p in pipes:
		p.b.use = p.use
		if sink.has("busy"):
			sink.busy[p.b.id] = sink.busy.get(p.b.id, 0.0) + p.use * step
	if not sink.has("seeds"):
		return
	sink.seeds += income * step
	sink.ideas += idea_rate * step
	sink.minutes += step
	sink.market += market_use * step
	var m: PackedFloat64Array = sink.made
	var q: PackedFloat64Array = sink.sold
	var e: PackedFloat64Array = sink.eaten
	for g in n:
		m[g] += made[g] * step
		q[g] += sold[g] * step
		e[g] += eaten[g] * step
	sink.made = m
	sink.sold = q
	sink.eaten = e


static func new_sink() -> Dictionary:
	var a := PackedFloat64Array()
	a.resize(Defs.goods.size())
	return {seeds = 0.0, ideas = 0.0, minutes = 0.0, market = 0.0, made = a.duplicate(), sold = a.duplicate(), eaten = a.duplicate(), busy = {}}
