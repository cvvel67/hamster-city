class_name Weather
extends RefCounted
## Short spells of weather while somebody is watching. Every spell helps somebody a little and
## takes nothing from anybody; an absence is always computed with a plain sky.

const SPELLS := {
	"rain": {time = [140.0, 210.0], rate = {"grain": 0.25, "berries": 0.25, "cocoa": 0.25}},
	"rainbow": {time = [70.0, 95.0], mood = 0.06},
	"breeze": {time = [130.0, 200.0], rate = {"fluff": 0.25, "flour": 0.25, "twigs": 0.25}},
	"fog": {time = [110.0, 170.0], luck = 1.0},
	"heat": {time = [140.0, 210.0], rate = {"honey": 0.25, "clay": 0.25}, throughput = 0.15},
	"snowfall": {time = [140.0, 220.0], price = {"scarves": 0.25, "lanterns": 0.25, "cakes": 0.25}},
	"stars": {time = [90.0, 140.0], idea = 0.5},
}
# how often a spell comes in each season
const ODDS := {
	"spring": {"rain": 5.0, "breeze": 3.0, "fog": 2.0},
	"summer": {"heat": 4.0, "rain": 3.0, "breeze": 2.0},
	"autumn": {"breeze": 4.0, "rain": 4.0, "fog": 3.0},
	"winter": {"snowfall": 7.0, "fog": 2.0},
}
const CALM := [150.0, 280.0]
const FIRST := 420.0                 # the first minutes of a new town stay sunny

var c: City
var s: CityState
var night := false                   # told by the view, the simulation has no sun


func _init(city: City) -> void:
	c = city
	s = city.s
	if s.weather.is_empty():
		s.weather = {kind = "", left = FIRST, last = "", next = ""}


func kind() -> String:
	return "" if c.away else s.weather.kind


func left() -> float:
	return s.weather.left


func _now() -> Dictionary:
	return SPELLS.get(kind(), {})


func rate(good: String) -> float:
	return _now().get("rate", {}).get(good, 0.0)


func price(good: String) -> float:
	return _now().get("price", {}).get(good, 0.0)


func value(k: String) -> float:
	return _now().get(k, 0.0)


func tick(sec: float) -> void:
	s.weather.left -= sec
	if s.weather.left > 0.0:
		return
	var was: String = s.weather.kind
	if was == "rain":
		begin("rainbow")
	elif was != "":
		begin("")
	else:
		var k := forecast()
		if (k == "stars" and not night) or (k == "heat" and night):
			s.weather.next = ""          # forecasts are made by hamsters and sometimes wrong
			k = forecast()
		begin(k)


## What the sky will do next; decided early, so a player can plan the wheel around it.
func forecast() -> String:
	if s.weather.kind == "rain":
		return "rainbow"
	if s.weather.get("next", "") == "":
		s.weather.next = _pick()
	return s.weather.next


func _pick() -> String:
	if night and c.season != "winter" and c.rng.randf() < 0.45:
		return "stars"
	var odds: Dictionary = ODDS[c.season]
	var sum := 0.0
	for k: String in odds:
		sum += odds[k] * (0.4 if k == s.weather.last else 1.0)
	var x := c.rng.randf() * sum
	for k: String in odds:
		x -= odds[k] * (0.4 if k == s.weather.last else 1.0)
		if x <= 0.0 and not (night and k == "heat"):
			return k
	return "breeze" if c.season != "winter" else "snowfall"


func begin(k: String) -> void:
	var was: String = s.weather.kind
	var span: Array = CALM if k == "" else SPELLS[k].time
	s.weather.kind = k
	s.weather.left = c.rng.randf_range(span[0], span[1])
	s.weather.next = ""
	if k != "":
		s.weather.last = k
		s.bump("w_" + k)
	if was == "rain":
		# mushrooms shoot up as soon as the clouds break
		c.stories.scatter("mushroom", 2)
	c.dirty_rates = true
	c.emit_event("weather", {kind = k, was = was})


## Coming back after a while always starts under a clear sky.
func reset() -> void:
	s.weather.kind = ""
	s.weather.next = ""
	s.weather.left = c.rng.randf_range(60.0, 150.0)
