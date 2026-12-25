class_name Resident
extends RefCounted
## A named hamster: looks, character, talent, home, job and a small life story.

var id := 0
var name := ""
var fur := 0
var mix := 0                        # 1 + coat of the second carer: raised here, patched like both
var cloth := 0
var wear := PackedStringArray()     # personal accessories
var trait_id := ""
var talent := ""
var hero := ""
var xp := 0.0
var level := 1
var home := 0
var job := 0
var pinned := false
var joined := 0.0
var hearts := 0                     # fulfilled wishes
var wish := {}                      # {kind, of, n, left}
var favourite := ""                 # good the hamster loves most
var kid := 0.0                      # unix time a little one came to town, 0 for grown-ups
var carers: Array = []              # who raised it
var raised := false                 # grew up here
var nest := false                   # brought a hammock along and needs no bed
var hat := ""                       # chosen by the player: "" the one for work, "-" none
var styled := false                 # has been dressed by the player
var pride := 0.0                    # has a monument, see Statues; worked out with every refresh, not saved


## Everything the shader has to know about a body, packed into one number.
static func code(coat: int, colour: int, n := 0, other := 0, child := false) -> int:
	return coat + 32 * colour + 512 * (n % 8) + 4096 * other + (131072 if child else 0)


func look() -> int:
	return code(fur, cloth, id, mix, kid > 0.0)


func efficiency(t: String) -> float:
	var e := 1.0 + 0.06 * (level - 1) + pride
	if t != "" and t == talent:
		e += 0.25
	if hero != "":
		e += 0.75
	var tr: Dictionary = Defs.trait_of.get(trait_id, {})
	if tr.get("effect", "") == "speed":
		e += float(tr.value)
	return e


func to_dict() -> Dictionary:
	return {id = id, name = name, fur = fur, cloth = cloth, wear = wear, trait_id = trait_id, talent = talent, hero = hero, xp = xp, level = level, home = home, job = job, pinned = pinned, joined = joined, hearts = hearts, wish = wish, favourite = favourite, mix = mix, kid = kid, carers = carers, raised = raised, nest = nest, hat = hat, styled = styled}


static func from_dict(d: Dictionary) -> Resident:
	var r := Resident.new()
	for k: String in d:
		r.set(k, d[k])
	return r
