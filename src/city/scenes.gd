class_name Scenes
extends RefCounted
## The street scenes themselves. Each one is a tiny play for hamsters.


static func make(id: String) -> StreetScene:
	match id:
		"tag": return Tag.new()
		"nap": return Nap.new()
		"picnic": return Picnic.new()
		"football": return Football.new()
		"plane": return Plane_.new()
		"band": return Band.new()
		"bubbles": return Bubbles.new()
		"story": return Story.new()
		"campfire": return Campfire.new()
		"birthday": return Birthday.new()
		"ants": return Ants.new()
		"lanterns": return Lanterns.new()
		"cat": return Cat.new()
		"leafpile": return LeafPile.new()
		"snowman": return Snowman.new()
		"snowballs": return Snowballs.new()
		"skating": return Skating.new()
		"duck": return Duck.new()
		"puddles": return Puddles.new()
		"dance": return Dance.new()
		"kite": return Kites.new()
		"hat": return Hat.new()
		"sunbath": return Sunbath.new()
		"stargaze": return Stargaze.new()
	return null


# --- everyday life ---------------------------------------------------------------------------

## Tag: one chases, the rest squeal and run.
class Tag extends StreetScene:
	var it := 0
	var calm := 0.0

	func prepare() -> void:
		tread = 0.0
		wide = 2.6
		span = 34.0
		for k in cast.size():
			var a := k * TAU / cast.size()
			mark(way(a) * 0.9, a + PI)

	func act(a: Agent, k: int) -> void:
		var target := -1
		if k == it:
			var prey: Agent = cast[(it + 1 + int(t / 5.0)) % cast.size()]
			if prey == a:
				prey = cast[(it + 1) % cast.size()]
			target = city.net.near(Vector2(prey.pos.x, prey.pos.z))
			if calm <= 0.0 and prey.pos.distance_to(a.pos) < 1.0:
				_caught(a, prey)
				return
		else:
			var out := (a.pos - cast[it].pos)
			out.y = 0.0
			var p := a.pos + out.normalized().rotated(Vector3.UP, rng.randf_range(-1.1, 1.1)) * rng.randf_range(1.6, 3.0)
			if p.distance_to(at) > 4.5:
				p = at + way(rng.randf() * TAU) * 1.5
			target = city.net.near(Vector2(p.x, p.z))
		a.steps = [["go", target, 1.9 if k == it else 1.75], ["do", Agent.IDLE, 0.1]]

	func _caught(a: Agent, prey: Agent) -> void:
		calm = 2.0
		it = cast.find(prey)
		fx.hearts((a.pos + prey.pos) * 0.5 + Vector3(0, 0.9, 0), 3)
		sound("squeak", -8.0, 1.1)
		a.steps = [["face", look(a.pos, prey.pos)], ["do", Agent.CHEER, 1.3]]
		prey.clear_plan()
		prey.steps = [["face", look(prey.pos, a.pos)], ["do", Agent.WOW, 1.2]]

	func run(dt: float) -> void:
		calm -= dt

	func subject() -> Vector3:
		var m := Vector3.ZERO
		for a in cast:
			m += a.pos
		return m / maxf(cast.size(), 1.0)


## A heap of sleeping hamsters.
class Nap extends StreetScene:
	func prepare() -> void:
		tread = 1.2
		wide = 1.25
		eye = 0.3
		span = 40.0
		var f := to_viewer()
		var spots := [Vector3(-0.42, 0, 0.0), Vector3(0.40, 0, 0.06), Vector3(0.0, 0, -0.40), Vector3(0.02, 0, 0.48)]
		for k in cast.size():
			mark(spots[k].rotated(Vector3.UP, f), f + [0.5, -0.6, 0.1, 2.9][k])

	func act(a: Agent, _k: int) -> void:
		pose(a, Agent.SLEEP)

	func run(_dt: float) -> void:
		if fmod(t, 3.4) < 0.02:
			sound("snore", -14.0, rng.randf_range(0.9, 1.3))


class Picnic extends StreetScene:
	func prepare() -> void:
		tread = 1.8
		wide = 1.9
		eye = 0.35
		var f := to_viewer() + 0.35
		prop("blanket", Vector3.ZERO, f)
		var spots := [Vector3(-1.22, 0, -0.10), Vector3(1.22, 0, 0.05), Vector3(-0.35, 0, -1.02), Vector3(0.45, 0, -1.02)]
		for k in cast.size():
			var p: Vector3 = spots[k].rotated(Vector3.UP, f)
			mark(p, look(p, Vector3.ZERO))

	func act(a: Agent, k: int) -> void:
		var roll := rng.randf()
		a.steps = [["face", look(a.pos, at)], ["do", Agent.SITEAT if roll < 0.6 else (Agent.SIT if roll < 0.85 else Agent.TALK), rng.randf_range(3.0, 6.0)]]
		if k == 0 and roll < 0.6:
			sound("munch", -14.0)


class Football extends StreetScene:
	var ball: MeshInstance3D
	var holder := 0
	var mode := "hold"
	var c := 0.0
	var passes := 0

	func prepare() -> void:
		tread = 2.3
		wide = 2.5
		eye = 0.3
		span = 46.0
		for k in cast.size():
			var a := to_viewer() + PI * 0.25 + k * TAU / cast.size()
			mark(way(a) * 1.75, a + PI)
		ball = prop("ball")

	func _feet(k: int) -> Vector3:
		return cast[k].pos + way(look(cast[k].pos, at)) * 0.36

	func begin() -> void:
		ball.position = _feet(0) - at

	func run(dt: float) -> void:
		c += dt
		for k in cast.size():
			var b := ball.position + at
			cast[k].want_yaw = look(cast[k].pos, b)
			if mode == "joy":
				pose(cast[k], Agent.CHEER)
			elif k != holder or mode == "hold":
				pose(cast[k], Agent.IDLE)
		match mode:
			"hold":
				if c > 0.4:
					mode = "kick"
					c = 0.0
					cue(cast[holder], Agent.KICK, 1.5)
			"kick":
				if c > 0.66:
					var to := (holder + rng.randi_range(1, cast.size() - 1)) % cast.size()
					var from := holder
					mode = "fly"
					sound("lift", -9.0, 1.4)
					toss(ball, _feet(from), _feet(to), 0.85, rng.randf_range(0.35, 1.1), func() -> void:
						holder = to
						c = 0.0
						passes += 1
						mode = "joy" if passes % 6 == 0 else "hold"
						if mode == "joy":
							fx.confetti(at + Vector3(0, 0.7, 0), 16, 0.6)
							sound("cheer", -9.0))
			"joy":
				if c > 1.8:
					mode = "hold"
					c = 0.0


## A paper plane goes back and forth.
class Plane_ extends StreetScene:
	var plane: MeshInstance3D
	var who := 0
	var mode := "hold"
	var c := 0.0

	func prepare() -> void:
		tread = 2.1
		wide = 2.6
		eye = 0.9
		span = 40.0
		var side := way(to_viewer() + PI * 0.5)
		for s: float in [-1.0, 1.0]:
			var p := side * s * 1.95
			mark(p, look(p, Vector3.ZERO))
		plane = prop("plane", side * -1.5 + Vector3(0, 0.6, 0))

	func run(dt: float) -> void:
		c += dt
		var a := cast[who]
		var b := cast[1 - who]
		a.want_yaw = look(a.pos, b.pos)
		b.want_yaw = look(b.pos, a.pos)
		if mode == "hold":
			pose(b, Agent.WAVE if c > 0.8 else Agent.IDLE)
			plane.position = a.pos - at + way(a.yaw) * 0.32 + Vector3(0, 0.45, 0)
			plane.rotation = Vector3(-0.2, a.yaw, 0)
			if c > 1.3:
				mode = "throw"
				c = 0.0
				cue(a, Agent.THROW, 1.3)
			else:
				pose(a, Agent.IDLE)
		elif mode == "throw":
			if c < 0.70:
				plane.position = a.pos - at + way(a.yaw) * (0.1 - 0.2 * c) + Vector3(0, 0.75 + 0.2 * c, 0)
			else:
				mode = "fly"
				c = 0.0
				sound("lift", -13.0, 1.6)
		else:
			var f := minf(c / 2.3, 1.0)
			var from := a.pos + Vector3(0, 0.85, 0)
			var to := b.pos + way(b.yaw) * 0.32 + Vector3(0, 0.45, 0)
			var swing := sin(f * PI) * 0.8
			var p := from.lerp(to, f) + way(look(a.pos, b.pos) + PI * 0.5) * sin(f * TAU) * 0.55 + Vector3(0, swing + sin(f * 9.0) * 0.12, 0)
			var d := p - (plane.position + at)
			if d.length() > 0.001:
				plane.rotation = Vector3(-atan2(d.y, Vector2(d.x, d.z).length()) * 0.8, atan2(d.x, d.z), sin(f * TAU) * -0.5)
			plane.position = p - at
			pose(b, Agent.WOW if f > 0.35 else Agent.IDLE)
			if f >= 1.0:
				who = 1 - who
				mode = "hold"
				c = 0.0
				sound("paper", -14.0, 1.3)


## Three musicians on a matchbox and whoever wants to listen.
class Band extends StreetScene:
	const PARTS := [["banjo", Agent.STRUM], ["flute", Agent.BLOW], ["drum", Agent.DRUM]]
	const TUNE := [0, 2, 4, 5, 4, 2, 3, 1, 0, 4, 7, 5, 4, 2, 1, 0]
	var beat := 0.0
	var step := 0

	func prepare() -> void:
		tread = 2.2
		wide = 2.3
		eye = 0.6
		span = 52.0
		var f := to_viewer()
		prop("stage", way(f) * -0.35, f)
		var side := way(f + PI * 0.5)
		for k in 3:
			mark(way(f) * -0.33 + side * (1 - k) * 0.54 + Vector3(0, 0.25, 0), f)
		var n := cast.size() - 3
		for k in n:
			var a := f + (k - (n - 1) * 0.5) * 0.55
			mark(way(a) * 1.85, a + PI)

	func begin() -> void:
		for k in 3:
			cast[k].tool = crowd.gear(PARTS[k][0])
			cast[k].pos = _marks[k][0]

	func act(a: Agent, k: int) -> void:
		if k < 3:
			a.want_yaw = _marks[k][1]
			pose(a, PARTS[k][1])
		else:
			a.steps = [["face", look(a.pos, at)], ["do", [Agent.DANCE, Agent.DANCE, Agent.CHEER, Agent.SIT][rng.randi() % 4], rng.randf_range(3.0, 6.0)]]

	func run(dt: float) -> void:
		beat -= dt
		if beat > 0.0:
			return
		beat = 0.34
		var note: int = TUNE[step % TUNE.size()]
		var scale := [0, 2, 4, 5, 7, 9, 11, 12]
		sound("coinlet", -17.0, pow(2.0, (scale[note] - 12) / 12.0))
		if step % 2 == 0:
			fx.notes(cast[step / 2 % 3].pos + Vector3(0, 0.95, 0), 1)
		step += 1
		if step % 64 == 0:
			for k in range(3, cast.size()):
				cast[k].clear_plan()
				cast[k].steps = [["do", Agent.CHEER, 1.6]]
			fx.seeds(at + Vector3(0, 0.6, 0), 5)
			sound("cheer", -9.0)


## Soap bubbles.
class Bubbles extends StreetScene:
	const N := 26
	var mm: MultiMesh
	var bits := []
	var puff := 0.0

	func prepare() -> void:
		wide = 1.9
		eye = 0.9
		var f := to_viewer()
		mark(Vector3.ZERO, f)
		for k in cast.size() - 1:
			var a := f + (k - (cast.size() - 2) * 0.5) * 1.5
			mark(way(a) * 1.25, a + PI)

	func begin() -> void:
		cast[0].tool = crowd.gear("wand")
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 14
		s.rings = 8
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = s
		mm.instance_count = N
		mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/bubble.gdshader")
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 9, 12))
		add_child(n)

	func act(a: Agent, k: int) -> void:
		if k == 0:
			pose(a, Agent.BLOW)
		elif rng.randf() < 0.55:
			cue(a, Agent.JUMP, 1.1)
		else:
			a.steps = [["do", Agent.WOW if rng.randf() < 0.6 else Agent.CHEER, rng.randf_range(1.0, 2.2)]]

	func run(dt: float) -> void:
		puff -= dt
		if puff <= 0.0 and bits.size() < N and t < span - 4.0:
			puff = rng.randf_range(0.12, 0.5)
			var f := cast[0].yaw
			bits.append([way(f) * 0.42 + Vector3(0, 0.55, 0), way(f + rng.randf_range(-0.7, 0.7)) * rng.randf_range(0.2, 0.6), rng.randf_range(0.10, 0.30), 0.0, rng.randf_range(3.0, 6.0), rng.randf() * TAU])
			if rng.randf() < 0.15:
				sound("bubble", -17.0, 1.4)
		var wind := view.world.atmosphere.wind
		for i in range(bits.size() - 1, -1, -1):
			var b: Array = bits[i]
			b[3] += dt
			b[0] += (b[1] * exp(-b[3] * 0.4) + Vector3(sin(b[3] * 1.7 + b[5]) * 0.12 + 0.10 * wind, 0.34, cos(b[3] * 1.3 + b[5]) * 0.12)) * dt
			if b[3] > b[4]:
				fx.splash(at + b[0], 2)
				bits.remove_at(i)
		for i in bits.size():
			var b: Array = bits[i]
			var s: float = b[2] * minf(b[3] * 5.0, 1.0) * (1.0 + 0.05 * sin(b[3] * 9.0 + b[5]))
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s * (1.0 + 0.06 * sin(b[3] * 7.0)), s)), b[0]))
		mm.visible_instance_count = bits.size()


## Bedtime story.
class Story extends StreetScene:
	func prepare() -> void:
		wide = 1.6
		eye = 0.4
		span = 50.0
		var f := to_viewer()
		mark(way(f) * -0.55, f)
		for k in cast.size() - 1:
			var a := f + (k - (cast.size() - 2) * 0.5) * 0.78
			mark(way(a) * 0.85, a + PI)

	func begin() -> void:
		cast[0].cargo = crowd.gear("c_book")

	func act(a: Agent, k: int) -> void:
		if k == 0:
			a.steps = [["do", Agent.READ, rng.randf_range(4.0, 7.0)], ["do", Agent.TALK, 2.0]]
		else:
			a.want_yaw = look(a.pos, cast[0].pos)
			a.steps = [["do", Agent.SIT, rng.randf_range(4.0, 7.0)], ["do", [Agent.WOW, Agent.SIT, Agent.SLEEP][rng.randi() % 3], rng.randf_range(1.2, 3.0)]]


class Campfire extends StreetScene:
	var wood := 0.0

	func prepare() -> void:
		wide = 1.7
		eye = 0.4
		span = 70.0
		prop("campfire")
		var f := to_viewer() + PI
		for k in cast.size():
			var a := f + (k - (cast.size() - 1) * 0.5) * 0.98
			mark(way(a) * 1.05, a + PI)
		view.buildings.show_fire(id, [Vector2(at.x, at.z), 4.2, 1.0, at.y])

	func begin() -> void:
		for k in cast.size():
			cast[k].tool = crowd.gear("banjo" if k == 1 else "marsh")

	func act(a: Agent, k: int) -> void:
		if k == 1:
			pose(a, Agent.STRUM, 0.8)
			if rng.randf() < 0.3:
				fx.notes(a.pos + Vector3(0, 0.9, 0), 1)
		else:
			a.steps = [["do", Agent.SITEAT if rng.randf() < 0.7 else Agent.SIT, rng.randf_range(4.0, 8.0)]]

	func run(dt: float) -> void:
		wood -= dt
		if wood <= 0.0:
			wood = rng.randf_range(0.5, 1.6)
			fx.embers(at + Vector3(0, 0.5, 0), 3)
			if rng.randf() < 0.5:
				sound("crackle", -11.0)

	func finish() -> void:
		view.buildings.hide_fire(id)


## Somebody in town has a birthday.
class Birthday extends StreetScene:
	func prepare() -> void:
		wide = 1.9
		eye = 0.5
		var f := to_viewer()
		for k in range(1, cast.size()):
			if cast[k].kid:                # nobody enjoys a birthday more
				var a := cast[0]
				cast[0] = cast[k]
				cast[k] = a
				break
		prop("table", Vector3.ZERO, f, 1.0, "decor")
		prop("cakes", Vector3(0, 0.44, 0), f, 0.62, "goods")
		for k in cast.size():
			var a := f + PI + (k - (cast.size() - 1) * 0.5) * 0.82 if k > 0 else f + PI
			if k > 0:
				a = f + PI + ((k + 1) / 2) * (0.95 if k % 2 == 1 else -0.95)
			mark(way(a) * 1.2, a + PI)

	func begin() -> void:
		var r := city.pop.by_id(cast[0].rid)
		for a in cast:
			a.hat = crowd.gear("party")
		cast[0].hat = crowd.gear("crown")
		fx.confetti(at + Vector3(0, 1.0, 0), 34, 0.9)
		sound("cheer", -7.0)
		moments.note.emit("birthday", r)

	func act(a: Agent, k: int) -> void:
		if k == 0:
			a.steps = [["do", [Agent.WOW, Agent.CHEER, Agent.SITEAT, Agent.WAVE][rng.randi() % 4], rng.randf_range(2.0, 3.6)]]
		else:
			a.steps = [["face", look(a.pos, at)], ["do", [Agent.CHEER, Agent.DANCE, Agent.SITEAT, Agent.TALK][rng.randi() % 4], rng.randf_range(2.0, 4.6)]]

	func run(_dt: float) -> void:
		if fmod(t, 9.0) < 0.02 and t > 1.0:
			fx.confetti(at + Vector3(0, 1.0, 0), 20, 0.7)
			fx.hearts(cast[0].pos + Vector3(0, 1.0, 0), 3)


## A caravan of ants crosses the town with crumbs, a leaf and a flag.
class Ants extends StreetScene:
	const LOADS := ["ant_d", "ant_a", "ant_b", "ant_a", "ant_c", "ant_b", "ant_a", "ant_c", "ant_b", "ant_a"]
	const GAP := 0.52
	var line := PackedVector3Array()
	var length := 0.0
	var gone := 0.0
	var ants: Array[MeshInstance3D] = []

	func prepare() -> void:
		tread = 0.0
		wide = 2.2
		eye = 0.15
		var best := PackedVector2Array()
		for i in 10:
			var a := rng.randf() * TAU
			var p := city.net.path(city.net.near(Vector2(at.x, at.z) + Vector2.from_angle(a) * 8.0), city.net.near(Vector2(at.x, at.z) - Vector2.from_angle(a) * 8.0))
			if p.size() > best.size() and p.size() < 40:
				best = p
		for q in best:
			line.append(Vector3(q.x, view.world.map.ground(q), q.y))
		for i in range(1, line.size()):
			length += line[i].distance_to(line[i - 1])
		span = (length + LOADS.size() * GAP) / 0.62
		started = true
		if length < 6.0:
			span = 0.0

	func begin() -> void:
		pass

	func _at(d: float) -> Array:
		var left := d
		for i in range(1, line.size()):
			var l := line[i].distance_to(line[i - 1])
			if left <= l:
				return [line[i - 1].lerp(line[i], left / maxf(l, 0.001)), look(line[i - 1], line[i])]
			left -= l
		return [line[-1], 0.0]

	func run(dt: float) -> void:
		gone += dt * 0.62
		for i in LOADS.size():
			var d := gone - i * GAP
			if i >= ants.size():
				if d < 0.05:
					break
				ants.append(prop(LOADS[i], Vector3.ZERO, 0.0, 0.92))
			var n := ants[i]
			if d >= length:
				n.visible = false
				continue
			var p := _at(clampf(d, 0.0, length))
			n.position = p[0] - at
			n.rotation.y = lerp_angle(n.rotation.y, p[1], minf(dt * 6.0, 1.0))
		notice(1.9, Agent.WOW if rng.randf() < 0.6 else Agent.WAVE, 2.4)

	func subject() -> Vector3:
		return _at(clampf(gone - ants.size() * GAP * 0.5, 0.0, length))[0] if line.size() > 1 else at

	func pretty() -> bool:
		return not over and ants.size() >= 6 and gone < length


## A walk with lanterns after dark.
class Lanterns extends StreetScene:
	var trail := PackedVector3Array()
	var turns := 0
	var glow := 0.0

	func prepare() -> void:
		tread = 0.0
		wide = 2.6
		span = 46.0
		for k in cast.size():
			mark(way(to_viewer() + k * TAU / cast.size()) * 0.62, to_viewer())

	func begin() -> void:
		for a in cast:
			a.tool = crowd.gear("lamp")
		trail.append(cast[0].pos)

	func act(a: Agent, k: int) -> void:
		if k > 0:
			a.wait = 0.2
			return
		var p := at + way(rng.randf() * TAU) * rng.randf_range(4.0, 9.0)
		a.steps = [["go", city.net.near(Vector2(p.x, p.z)), 0.75], ["do", Agent.CHEER if turns % 3 == 2 else Agent.IDLE, 0.8]]
		turns += 1

	func run(dt: float) -> void:
		var head := cast[0].pos
		if trail[-1].distance_to(head) > 0.12:
			trail.append(head)
		glow -= dt
		if glow <= 0.0:
			glow = 0.2
			for k in cast.size():
				view.buildings.fires["lamp%d" % k] = [Vector2(cast[k].pos.x, cast[k].pos.z), 1.9, 0.75, cast[k].pos.y]
			view.world.show_fires(view.buildings.fires.values())
		for k in range(1, cast.size()):
			var back := k * 0.78
			var i := trail.size() - 1
			var d := trail[i].distance_to(head)
			while i > 0 and d < back:
				d += trail[i].distance_to(trail[i - 1])
				i -= 1
			var a := cast[k]
			var goal := trail[i]
			var step := goal - a.pos
			if d < back - 0.1 or step.length() < 0.05:
				pose(a, Agent.IDLE)
			else:
				drive(a, a.pos + step.limit_length(dt * 1.25), Agent.WALK, 0.9)

	func finish() -> void:
		for k in 12:
			view.buildings.fires.erase("lamp%d" % k)
		view.world.show_fires(view.buildings.fires.values())

	func subject() -> Vector3:
		return cast[cast.size() / 2].pos if cast.size() > 0 else at


## The shadow of a cat slides over the town. Everybody freezes. Then a ball of yarn rolls in.
class Cat extends StreetScene:
	const HIGH := 15.0
	var parts := {}
	var dir := Vector3.RIGHT
	var gone := -13.0
	var yarn := false

	func prepare() -> void:
		tread = 0.0
		wide = 5.0
		eye = 0.2
		span = 13.0
		started = true
		dir = view.rig.cam.global_basis.x
		dir.y = 0.0
		dir = dir.normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
		var root := Node3D.new()
		add_child(root)
		parts.root = root
		for e: Array in [["body", Vector3.ZERO], ["head", Vector3(4.6, 0, -1.7)], ["tail", Vector3(-3.7, 0, -0.5)], ["l0", Vector3(2.6, 0, 0.9)], ["l1", Vector3(1.7, 0, 0.9)], ["l2", Vector3(-2.2, 0, 0.9)], ["l3", Vector3(-3.0, 0, 0.9)]]:
			var n := MeshInstance3D.new()
			n.mesh = Models.mesh("cat", "leg" if e[0].begins_with("l") else e[0])
			n.material_override = Models.world_mat
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			n.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
			n.position = e[1]
			root.add_child(n)
			parts[e[0]] = n
		sound("purr", -4.0)

	## The cat walks where its shadow falls on the middle of the view.
	func run(dt: float) -> void:
		gone += dt * 2.15
		var sun := view.world.atmosphere.sun.global_basis.z
		var lift := sun * (HIGH / maxf(sun.y, 0.25))
		var root: Node3D = parts.root
		root.position = dir * gone + lift
		var up := -view.rig.cam.global_basis.y
		up.y = 0.0
		var side := dir.cross(Vector3.UP)
		# paws towards the viewer, so the silhouette reads the right way up
		var flip := side.dot(view.rig.cam.global_basis.z) > 0.0
		root.basis = Basis(dir, Vector3.UP if flip else Vector3.DOWN, side if flip else -side)
		var w := t * 2.6
		for k in 4:
			(parts["l%d" % k] as Node3D).rotation.y = sin(w + [0.0, PI, PI * 0.9, -0.1][k]) * 0.42
		(parts.head as Node3D).rotation.y = sin(t * 0.9) * 0.07
		(parts.tail as Node3D).rotation.y = sin(t * 1.4) * 0.30
		var here := at + dir * gone
		for a in crowd.agents:
			if a.rid > 0 and not a.hidden and a.scene == null and not _there.has(a) and absf((a.pos - here).dot(dir)) < 4.2 and absf((a.pos - here).dot(side)) < 5.5:
				_there[a] = true
				crowd.react(a, Agent.COWER, rng.randf_range(3.2, 4.4), here)
				if rng.randf() < 0.12:
					sound("squeak", -9.0, 1.25)
		if gone > 7.0 and not yarn:
			yarn = true
			sound("meow", -5.0)
			city.stories.scatter("yarn", 1, Vector2i(int(at.x), int(at.z)))

	func subject() -> Vector3:
		return at + dir * clampf(gone, -7.0, 7.0)

	func pretty() -> bool:
		return not over and absf(gone) < 8.0


# --- seasons -------------------------------------------------------------------------------------

class LeafPile extends StreetScene:
	var pile: MeshInstance3D
	var who := 0
	var c := 0.0
	var mode := "run"
	var from := Vector3.ZERO

	func prepare() -> void:
		tread = 2.2
		wide = 2.2
		eye = 0.5
		var f := to_viewer()
		pile = prop("leafpile", Vector3.ZERO, f, 1.15)
		for k in cast.size():
			var p := way(f + PI * 0.5 + (k - 1) * 0.28) * 2.05
			mark(p, look(p, Vector3.ZERO))

	func begin() -> void:
		c = 0.0
		mode = "run"
		from = cast[0].pos

	func act(a: Agent, k: int) -> void:
		if k != who:
			a.steps = [["face", look(a.pos, at)], ["do", Agent.CHEER if rng.randf() < 0.4 else Agent.IDLE, rng.randf_range(0.6, 1.2)]]

	func run(dt: float) -> void:
		c += dt
		var a := cast[who]
		match mode:
			"run":
				var edge := at + (from - at).normalized() * 0.95
				var d := from.distance_to(edge) / 2.4
				if c < d:
					drive(a, from.lerp(edge, c / d), Agent.RUN, 1.1)
				else:
					mode = "jump"
					c = 0.0
					from = a.pos
					a.want_yaw = look(a.pos, at)
					cue(a, Agent.JUMP, 1.2)
			"jump":
				a.pos = from.lerp(at + Vector3(0, 0.30, 0), smoothstep(0.0, 1.0, minf(c / 1.05, 1.0)))
				if c > 1.0:
					mode = "deep"
					c = 0.0
					fx.leaves(at + Vector3(0, 0.3, 0), 16, Color("e8963a"))
					fx.leaves(at + Vector3(0, 0.3, 0), 12, Color("c9502e"))
					sound("rustle", -4.0)
					pile.scale = Vector3(1.4, 0.62, 1.4)
					create_tween().tween_property(pile, "scale", Vector3.ONE * 1.15, 1.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			"deep":
				a.pos = at + Vector3(0, 0.30, 0)
				pose(a, Agent.CHEER if c < 1.6 else Agent.IDLE)
				if c > 2.0:
					a.steps = [["to", _marks[who][0], 1.5], ["face", _marks[who][1]]]
					a.wait = 0.0
					who = (who + 1) % cast.size()
					from = cast[who].pos
					mode = "run"
					c = -0.8 if cast[who].path.is_empty() else -2.0


class Snowman extends StreetScene:
	var ball: MeshInstance3D
	var stage := 0

	func prepare() -> void:
		tread = 1.9
		wide = 1.9
		eye = 0.75
		span = 100.0
		ball = prop("snow1", way(to_viewer() + 1.0) * 1.35, 0.0, 0.25)
		for k in cast.size():
			mark(way(to_viewer() + 1.0 + k * 0.7) * 1.7, to_viewer() + PI)

	func act(a: Agent, k: int) -> void:
		if stage < 2:
			a.wait = 0.2
		elif stage == 2:
			a.steps = [["face", look(a.pos, at)], ["do", Agent.HAMMER if rng.randf() < 0.5 else Agent.PICK, rng.randf_range(1.4, 2.4)]]
		elif t < 24.0:
			a.steps = [["face", look(a.pos, at)], ["do", [Agent.CHEER, Agent.DANCE, Agent.WOW][(k + int(t)) % 3], rng.randf_range(1.6, 3.0)]]
		else:
			cast.erase(a)
			let_go(a)

	func run(_dt: float) -> void:
		if stage == 0:
			var u := minf(t / 9.0, 1.0)
			var ang := to_viewer() + 1.0 + u * 7.0
			var p := way(ang) * 1.35 * (1.0 - u)
			ball.position = p
			ball.scale = Vector3.ONE * lerpf(0.25, 1.0, u)
			ball.rotation = Vector3(t * 2.0, ang, 0)
			for k in cast.size():
				var back := way(ang - 0.5 - k * 0.55 * (1.0 - u)) * (1.35 * (1.0 - u) + 0.35 + 0.25 * u) if u < 0.98 else way(ang - 0.5 - k * 0.9) * 0.85
				drive(cast[k], at + back, Agent.WALK, 0.8)
				cast[k].want_yaw = look(cast[k].pos, at + p)
			if rng.randf() < 0.06:
				fx.dust(at + p, 0.25, 3, Color("f4f8ff"))
			if u >= 1.0:
				stage = 1
				ball.rotation = Vector3(0, to_viewer(), 0)
		elif stage == 1 and t > 10.5:
			stage = 2
			swap(ball, "snow2")
			sound("place", -8.0)
			fx.dust(at, 0.4, 8, Color("f4f8ff"))
		elif stage == 2 and t > 16.0:
			stage = 3
			swap(ball, "snow3")
			fx.confetti(at + Vector3(0, 1.3, 0), 26, 0.8)
			sound("goal", -8.0)

	func pretty() -> bool:
		return stage == 3 and not over


class Snowballs extends StreetScene:
	var balls := []
	var ready_in := []

	func prepare() -> void:
		tread = 2.3
		wide = 2.6
		eye = 0.5
		var side := way(to_viewer() + PI * 0.5)
		var deep := way(to_viewer())
		for k in 4:
			var p := side * (1.75 if k < 2 else -1.75) + deep * (0.65 if k % 2 == 0 else -0.65)
			mark(p, look(p, Vector3.ZERO))
			var b := prop("snow1", Vector3(0, -3, 0), 0.0, 0.17)
			b.visible = false
			balls.append(b)
			ready_in.append(0.4 + k * 0.55)

	func run(dt: float) -> void:
		for k in 4:
			var a := cast[k]
			ready_in[k] -= dt
			if ready_in[k] > 0.0:
				if a.wait <= 0.05:
					pose(a, Agent.IDLE)
				continue
			ready_in[k] = rng.randf_range(2.6, 4.2)
			var foe := cast[(2 if k < 2 else 0) + rng.randi() % 2]
			a.want_yaw = look(a.pos, foe.pos)
			cue(a, Agent.THROW, 1.35)
			var b: MeshInstance3D = balls[k]
			after(0.70, _throw.bind(b, a, foe))

	func _throw(b: MeshInstance3D, a: Agent, foe: Agent) -> void:
		if over:
			return
		b.visible = true
		toss(b, a.pos + Vector3(0, 0.75, 0), foe.pos + Vector3(rng.randf_range(-0.2, 0.2), 0.45, rng.randf_range(-0.2, 0.2)), 0.6, 0.45, func() -> void:
			b.visible = false
			fx.dust(foe.pos + Vector3(0, 0.45, 0), 0.22, 7, Color("f7faff"))
			sound("place", -15.0, 1.8)
			if foe.clip != Agent.THROW and not over:
				pose(foe, [Agent.WOW, Agent.CHEER, Agent.COWER][rng.randi() % 3])
				foe.wait = 0.9)


## Skating on the frozen pond.
class Skating extends StreetScene:
	const R := 1.9
	var shore: Array[Vector3] = []
	var spin := []

	func prepare() -> void:
		tread = 0.0
		wide = 2.6
		eye = 0.35
		span = 48.0
		var s := moments._shore(at)
		for k in cast.size():
			mark(s - at + Vector3((k - 1) * 0.4, 0, 0), look(s, at))
			spin.append(k * TAU / cast.size())

	func begin() -> void:
		for a in cast:
			shore.append(a.pos)

	func _track(k: int, u: float) -> Vector3:
		if k == 0:
			return at + Vector3(sin(u) * R, 0.03, sin(u * 2.0) * R * 0.52)
		var r := R * (0.72 + 0.25 * (k % 2))
		return at + Vector3(cos(u) * r, 0.03, sin(u) * r)

	func run(dt: float) -> void:
		var on := smoothstep(0.0, 2.6, t) * (1.0 - smoothstep(span - 2.8, span - 0.2, t))
		for k in cast.size():
			spin[k] += dt * (0.95 if k == 0 else 0.80) * (1.0 if k % 2 == 0 else -1.0)
			drive(cast[k], shore[k].lerp(_track(k, spin[k]), on), Agent.SKATE)
		if rng.randf() < dt * 0.4:
			sound("clink", -20.0, 1.6)

	func finish() -> void:
		for k in mini(cast.size(), shore.size()):
			cast[k].pos = shore[k]


## A rubber duck as big as a cart drifts on the pond.
class Duck extends StreetScene:
	var duck: MeshInstance3D
	var quack := 2.0
	var shore := Vector3.ZERO
	var aboard := false

	func prepare() -> void:
		tread = 0.0
		wide = 2.4
		eye = 0.6
		span = 52.0
		duck = prop("duck", Vector3(0, -0.08, 0), to_viewer(), 0.95)
		var s := moments._shore(at)
		for k in cast.size():
			mark(s - at + Vector3((k - 1) * 0.45, 0, 0), look(s, at))

	func begin() -> void:
		shore = cast[0].pos
		fx.sparkle(cast[0].pos + Vector3(0, 0.5, 0), 8, 0.5)
		aboard = true

	func act(a: Agent, k: int) -> void:
		if k > 0:
			a.steps = [["face", look(a.pos, at)], ["do", [Agent.WAVE, Agent.CHEER, Agent.WOW, Agent.SIT][rng.randi() % 4], rng.randf_range(2.0, 3.5)]]

	func run(dt: float) -> void:
		var u := t * 0.21
		var p := Vector3(cos(u) * 0.75 - 0.75, -0.08 + sin(t * 2.1) * 0.035, sin(u) * 0.75)
		duck.position = p
		duck.rotation = Vector3(sin(t * 1.7) * 0.05, to_viewer() + sin(t * 0.33) * 0.9, sin(t * 2.3) * 0.06)
		if aboard:
			var a := cast[0]
			a.pos = at + p + way(duck.rotation.y) * -0.16 + Vector3(0, 0.62, 0)
			a.want_yaw = duck.rotation.y
			a.yaw = duck.rotation.y
			pose(a, Agent.CHEER if fmod(t, 9.0) < 2.2 else Agent.SIT)
			a.pos = at + p + way(duck.rotation.y) * -0.16 + Vector3(0, 0.60, 0)
		quack -= dt
		if quack <= 0.0:
			quack = rng.randf_range(4.0, 8.0)
			sound("quack", -7.0, 0.8)
			fx.splash(at + p + way(duck.rotation.y) * 0.7, 5)

	func finish() -> void:
		if aboard and cast.size() > 0:
			cast[0].pos = shore


# --- weather --------------------------------------------------------------------------------------------

class Puddles extends StreetScene:
	func prepare() -> void:
		wide = 1.9
		eye = 0.4
		for k in cast.size():
			var a := to_viewer() + k * TAU / cast.size()
			mark(way(a) * 0.8, a + PI)

	func act(a: Agent, k: int) -> void:
		if rng.randf() < 0.72:
			cue(a, Agent.JUMP, 1.1)
			var p := a.pos
			after(1.0, func() -> void:
				fx.splash(p + Vector3(0, 0.05, 0), 12)
				if k == 0 or rng.randf() < 0.4:
					sound("splash", -10.0, rng.randf_range(1.0, 1.4)))
		else:
			var p := at + way(rng.randf() * TAU) * rng.randf_range(0.3, 1.0)
			a.steps = [["to", p, 1.5], ["do", Agent.CHEER if rng.randf() < 0.4 else Agent.WOW, 0.7]]


## Ring dance under the rainbow.
class Dance extends StreetScene:
	func prepare() -> void:
		tread = 1.9
		wide = 2.2
		eye = 0.5
		for k in cast.size():
			var a := k * TAU / cast.size()
			mark(way(a) * 1.3, a + PI)

	func run(dt: float) -> void:
		var hop := fmod(t, 8.0) > 6.0
		for k in cast.size():
			var a := k * TAU / cast.size() + minf(t, fmod(t, 8.0) + floorf(t / 8.0) * 6.0) * 0.55
			if hop:
				cast[k].want_yaw = a + PI
				pose(cast[k], Agent.CHEER)
			else:
				drive(cast[k], at + way(a) * (1.3 + 0.06 * sin(t * 5.0)), Agent.DANCE)
				cast[k].want_yaw = a + PI
		if fmod(t, 8.0) < dt:
			fx.hearts(at + Vector3(0, 0.8, 0), 4)
			sound("musicbox", -12.0)


## Two kites on strings.
class Kites extends StreetScene:
	var kites := []
	var lines := []

	func prepare() -> void:
		tread = 0.0
		wide = 3.0
		eye = 1.7
		span = 50.0
		for k in 2:
			mark(way(to_viewer() + PI * k) * 0.7, to_viewer())

	func begin() -> void:
		for k in 2:
			kites.append(prop("kite_a" if k == 0 else "kite_b", cast[k].pos - at + Vector3(0, 1.0, 0), 0.0, 1.25))
			var l := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.012, 0.012, 1.0)
			l.mesh = b
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("fff6e2")
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			l.material_override = m
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(l)
			lines.append(l)

	func act(a: Agent, k: int) -> void:
		if rng.randf() < 0.55:
			var p := at + way(rng.randf() * TAU) * rng.randf_range(1.5, 4.0)
			a.steps = [["go", city.net.near(Vector2(p.x, p.z)), 1.6], ["do", Agent.WAVE, 1.2]]
		else:
			a.want_yaw = look(a.pos, at + (kites[k] as Node3D).position)
			a.steps = [["do", Agent.WAVE, rng.randf_range(2.0, 3.5)]]

	func run(dt: float) -> void:
		for k in 2:
			var a := cast[k]
			var n: MeshInstance3D = kites[k]
			var up := minf(t / 3.0, 1.0)
			var goal := a.pos - at + Vector3(1.5 + 0.5 * sin(t * 0.7 + k * 2.0), 0.8 + 2.3 * up + 0.35 * sin(t * 1.3 + k * 3.0), 0.9 + 0.7 * sin(t * 0.9 + k))
			n.position = n.position.lerp(goal, 1.0 - exp(-dt * 1.9))
			var hand := a.pos - at + way(a.yaw + 0.6) * 0.25 + Vector3(0, 0.72, 0)
			var d := n.position - hand
			var l: MeshInstance3D = lines[k]
			l.position = hand + d * 0.5
			if d.length() > 0.05:
				l.basis = Basis.looking_at(d.normalized(), Vector3.RIGHT).scaled_local(Vector3(1, 1, d.length()))
			n.rotation = Vector3(-0.35, view.rig.yaw + 0.25 * sin(t * 1.1 + k), 0.35 * sin(t * 1.9 + k * 2.0) - 0.25)

	func subject() -> Vector3:
		return (cast[0].pos + cast[1].pos) * 0.5 if cast.size() > 1 else at


## The wind has taken somebody's hat. A tap brings it back.
class Hat extends StreetScene:
	var hat: MeshInstance3D
	var back := -1.0
	var from := Vector3.ZERO

	func prepare() -> void:
		tread = 0.0
		wide = 2.6
		eye = 0.8
		span = 40.0
		mark(Vector3.ZERO, to_viewer())
		hat = prop("hat", Vector3(0, 0.95, 0), 0.0, 1.15)

	func begin() -> void:
		sound("squeak", -6.0, 0.9)

	func act(a: Agent, _k: int) -> void:
		if back >= 0.0:
			a.wait = 0.2
			return
		var p := at + hat.position
		a.steps = [["go", city.net.near(Vector2(p.x, p.z)), 1.9], ["do", Agent.JUMP if rng.randf() < 0.0 else Agent.WAVE, 0.5]]

	func run(dt: float) -> void:
		var a := cast[0]
		if back < 0.0:
			var goal := Vector3(sin(t * 0.55) * 3.2, 1.35 + 0.65 * sin(t * 1.7), sin(t * 0.83 + 1.0) * 2.6)
			hat.position = hat.position.lerp(goal, 1.0 - exp(-dt * 2.0))
			hat.rotation = Vector3(0.35 * sin(t * 2.3), t * 3.4, 0.3 * cos(t * 1.9))
			if t > span - 3.0:
				_catch()
			return
		back += dt / 0.9
		var f := smoothstep(0.0, 1.0, minf(back, 1.0))
		hat.position = from.lerp(a.pos - at + Vector3(0, 0.80 * a.size, 0), f) + Vector3(0, sin(f * PI) * 0.6, 0)
		hat.rotation = Vector3(0, lerp_angle(hat.rotation.y, a.yaw, f), 0)
		if back >= 1.0 and back - dt / 0.9 < 1.0:
			cue(a, Agent.CHEER, 2.4)
			fx.hearts(a.pos + Vector3(0, 1.1, 0), 5)
			sound("goal", -9.0, 1.2)
		if back > 4.0:
			stop()

	func _catch() -> void:
		if back >= 0.0:
			return
		back = 0.0
		from = hat.position
		var a := cast[0]
		a.clear_plan()
		pose(a, Agent.WOW)

	func touched() -> void:
		_catch()

	func subject() -> Vector3:
		return (cast[0].pos + at + Vector3(hat.position.x, 0, hat.position.z)) * 0.5 if cast.size() > 0 and hat else at


class Sunbath extends StreetScene:
	func prepare() -> void:
		wide = 1.8
		eye = 0.5
		var f := to_viewer() + 0.4
		prop("lounger", Vector3.ZERO, f)
		mark(way(f) * -0.02 + Vector3(0, 0.26, 0), f)
		mark(way(f + PI * 0.5) * -0.95, f + 0.3)

	func begin() -> void:
		cast[0].tool = crowd.gear("glasses")
		cast[0].pos = _marks[0][0]
		cast[1].tool = crowd.gear("cup")

	func act(a: Agent, k: int) -> void:
		if k == 0:
			a.pos = _marks[0][0]
			pose(a, Agent.SIT, 0.7)
		else:
			a.steps = [["face", _marks[1][1]], ["do", Agent.SITEAT if rng.randf() < 0.6 else Agent.SIT, rng.randf_range(4.0, 7.0)]]


class Stargaze extends StreetScene:
	func prepare() -> void:
		wide = 1.8
		eye = 0.7
		span = 60.0
		var f := to_viewer() + PI * 0.75
		prop("telescope", Vector3.ZERO, f)
		mark(way(f) * -0.62, f)
		for k in cast.size() - 1:
			var p := way(f + PI + 0.9 + k * 0.62) * 1.25
			mark(p, f + rng.randf_range(-0.3, 0.3))

	func act(a: Agent, k: int) -> void:
		if k == 0:
			a.steps = [["do", Agent.WOW, rng.randf_range(2.0, 4.0)], ["do", Agent.IDLE, rng.randf_range(2.0, 4.0)]]
		else:
			a.steps = [["do", Agent.SIT if rng.randf() < 0.65 else Agent.WOW, rng.randf_range(3.0, 6.0)]]
