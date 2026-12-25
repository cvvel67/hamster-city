class_name Atmosphere
extends Node3D
## Sun, sky, day cycle, seasons and weather. Everything reaches the shaders through global parameters.

signal phase_changed(is_night: bool)

const DAY_LENGTH := 540.0          # seconds of real time per game day
const SEASONS := ["spring", "summer", "autumn", "winter"]

# time, sun colour, energy, ambient sky, ambient ground, backdrop top, backdrop bottom
const KEYS := [
	[0.00, Color("86a6ff"), 0.40, Vector3(0.075, 0.120, 0.300), Vector3(0.045, 0.060, 0.150), Color("0f1a38"), Color("2a3d6b")],
	[0.17, Color("86a6ff"), 0.36, Vector3(0.090, 0.135, 0.310), Vector3(0.055, 0.068, 0.155), Color("172446"), Color("3a4c7a")],
	[0.24, Color("ffb184"), 0.58, Vector3(0.300, 0.300, 0.440), Vector3(0.230, 0.185, 0.200), Color("8fa7c9"), Color("ffd2ae")],
	[0.31, Color("ffe0b0"), 0.84, Vector3(0.330, 0.370, 0.480), Vector3(0.290, 0.250, 0.210), Color("a5d3e2"), Color("f3ecc8")],
	[0.45, Color("fff0d0"), 0.90, Vector3(0.345, 0.405, 0.520), Vector3(0.310, 0.280, 0.235), Color("9fd3e6"), Color("dff0cf")],
	[0.66, Color("ffeecb"), 0.90, Vector3(0.345, 0.400, 0.510), Vector3(0.310, 0.275, 0.225), Color("a3d2e0"), Color("e6efc6")],
	[0.76, Color("ffc078"), 0.88, Vector3(0.330, 0.330, 0.430), Vector3(0.290, 0.230, 0.185), Color("b9b9cf"), Color("ffd9a0")],
	[0.83, Color("ff9463"), 0.60, Vector3(0.270, 0.250, 0.400), Vector3(0.195, 0.150, 0.185), Color("7d7fae"), Color("f2a37e")],
	[0.89, Color("8ea9ff"), 0.36, Vector3(0.100, 0.135, 0.320), Vector3(0.062, 0.068, 0.160), Color("1f2b55"), Color("51568a")],
	[1.00, Color("86a6ff"), 0.40, Vector3(0.075, 0.120, 0.300), Vector3(0.045, 0.060, 0.150), Color("0f1a38"), Color("2a3d6b")],
]
# ground tint rgb + strength, leaf tint rgb + strength, snow
const SEASON_LOOK := {
	"spring": [Vector4(0.50, 0.53, 0.47, 0.6), Vector4(0.52, 0.54, 0.46, 0.5), 0.0],
	"summer": [Vector4(0.50, 0.50, 0.50, 0.0), Vector4(0.50, 0.50, 0.50, 0.0), 0.0],
	"autumn": [Vector4(0.66, 0.52, 0.36, 0.75), Vector4(1.00, 0.55, 0.22, 0.85), 0.0],
	"winter": [Vector4(0.52, 0.50, 0.55, 0.7), Vector4(0.60, 0.52, 0.48, 0.6), 1.0],
}

var time_of_day := 0.36
var season := "summer"
var running := true
var time_scale := 1.0
var real_clock := false              # follow the player's own clock instead of the short town day
var city_time := 0.0
var sun: DirectionalLight3D
var env: Environment
var night_amount := 0.0
var cloud := 0.0                     # 0 clear .. 1 overcast
var haze := 0.0                      # 0 clear .. 1 thick morning fog
var heat := 0.0
var wind := 1.0
var wet := 0.0
var view_dist := 34.0                # camera distance, told by the rig for the depth of the fog
var _season_mix := {}
var _was_night := false
var _rush := Vector2.ZERO            # how much of the day is still to be hurried through, and how fast
var stay := false                    # a feast keeps its evening even when the town follows the real clock
var _backdrop: CanvasLayer


func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 1.3
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR if Models.compat else Environment.BG_CANVAS
	env.background_canvas_max_layer = -10
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	if Models.compat:
		var sheet := MeshInstance3D.new()
		sheet.mesh = QuadMesh.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/backdrop3d.gdshader")
		sheet.material_override = m
		sheet.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)
		set_season(season, true)
		apply()
		return
	_backdrop = CanvasLayer.new()
	_backdrop.layer = -10
	var cr := ColorRect.new()
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://assets/shaders/backdrop.gdshader")
	cr.material = sm
	_backdrop.add_child(cr)
	add_child(_backdrop)
	set_season(season, true)
	apply()


func _process(dt: float) -> void:
	city_time = fmod(city_time + dt * time_scale, 3600.0)
	if _rush.x > 0.0:
		var step := minf(_rush.y * dt, _rush.x)
		_rush.x -= step
		time_of_day = fposmod(time_of_day + step, 1.0)
	elif running and real_clock and stay:
		pass
	elif running and real_clock:
		var n := Time.get_time_dict_from_system()
		time_of_day = (n.hour + n.minute / 60.0 + n.second / 3600.0) / 24.0
	elif running:
		# nights pass quicker than days, the town is at its best when it is busy
		var pace := 1.9 if night_amount > 0.75 else 1.0
		time_of_day = fposmod(time_of_day + dt * time_scale * pace / DAY_LENGTH, 1.0)
	apply()


## Sends the day on to a given hour within a few seconds. An hour that has just passed is left alone.
func hurry(to: float, sec: float) -> void:
	var d := fposmod(to - time_of_day, 1.0)
	_rush = Vector2(d, d / maxf(sec, 0.1)) if d < 0.75 else Vector2.ZERO


## The evening is over: a town that follows the real clock catches up with it.
func release() -> void:
	stay = false
	if real_clock and running:
		var n := Time.get_time_dict_from_system()
		var now: float = (n.hour + n.minute / 60.0) / 24.0
		var d := fposmod(now - time_of_day, 1.0)
		_rush = Vector2(d, maxf(d / 6.0, 0.01))


func is_night() -> bool:
	return night_amount > 0.5


func hour() -> float:
	return time_of_day * 24.0


func set_season(s: String, instant := false) -> void:
	season = s
	var look: Array = SEASON_LOOK[s]
	if instant or _season_mix.is_empty() or not is_inside_tree():
		_season_mix = {g = look[0], l = look[1], s = look[2]}
		_push_season()
		return
	var from := _season_mix.duplicate()
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		_season_mix = {g = from.g.lerp(look[0], k), l = from.l.lerp(look[1], k), s = lerpf(from.s, look[2], k)}
		_push_season(), 0.0, 1.0, 6.0).set_trans(Tween.TRANS_SINE)


func _push_season() -> void:
	RenderingServer.global_shader_parameter_set("season_ground", _season_mix.g)
	RenderingServer.global_shader_parameter_set("season_leaf", _season_mix.l)
	RenderingServer.global_shader_parameter_set("snow", _season_mix.s)


## Low mist: thin near the camera, thicker towards the far end of the town and close to the ground.
func _fog(tint: Color) -> void:
	env.fog_enabled = haze > 0.01
	if haze <= 0.01:
		return
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = tint.lightened(0.06)
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.0
	env.fog_depth_begin = view_dist * 0.88
	env.fog_depth_end = view_dist * 1.75
	env.fog_depth_curve = 1.0
	env.fog_density = 0.92 * haze
	env.fog_height = 0.9
	env.fog_height_density = 0.10 * haze


func apply() -> void:
	var t := time_of_day
	var i := 0
	while i < KEYS.size() - 2 and KEYS[i + 1][0] < t:
		i += 1
	var a: Array = KEYS[i]
	var b: Array = KEYS[i + 1]
	var k := smoothstep(0.0, 1.0, inverse_lerp(a[0], b[0], t))
	var sky: Vector3 = (a[3] as Vector3).lerp(b[3], k)
	var gnd: Vector3 = (a[4] as Vector3).lerp(b[4], k)
	var top: Color = (a[5] as Color).lerp(b[5], k)
	var bot: Color = (a[6] as Color).lerp(b[6], k)
	sun.light_color = (a[1] as Color).lerp(b[1], k)
	sun.light_energy = lerpf(a[2], b[2], k)
	sun.shadow_opacity = 1.0
	var day_part := 1.0 - night_amount
	if cloud > 0.0:
		sun.light_energy *= 1.0 - 0.42 * cloud
		sun.light_color = sun.light_color.lerp(Color("d5e2ee"), cloud * 0.65 * day_part)
		sun.shadow_opacity = 1.0 - 0.55 * cloud
		sky = sky.lerp(Vector3(0.300, 0.365, 0.435), cloud * 0.55 * day_part)
		top = top.lerp(Color("8ba6b4"), cloud * 0.85 * day_part)
		bot = bot.lerp(Color("c3d0cc"), cloud * 0.85 * day_part)
	if haze > 0.0:
		var veil := Color("dfe6e2").lerp(Color("47557c"), night_amount)
		sun.light_energy *= 1.0 - 0.22 * haze
		sun.shadow_opacity = minf(sun.shadow_opacity, 1.0 - 0.4 * haze)
		top = top.lerp(veil, haze * 0.8)
		bot = bot.lerp(veil, haze * 0.9)
	if heat > 0.0:
		sun.light_color = sun.light_color.lerp(Color("ffe39a"), heat * 0.55 * day_part)
		sun.light_energy *= 1.0 + 0.10 * heat * day_part
		bot = bot.lerp(Color("ffe7a8"), heat * 0.5 * day_part)
	_fog(bot)
	# light always comes from the upper left of the default view so facades stay readable
	var day := clampf((t - 0.22) / 0.62, 0.0, 1.0)
	var az := lerpf(38.0, 104.0, day) if t > 0.2 and t < 0.86 else 70.0
	var el := (30.0 + 26.0 * sin(day * PI)) if t > 0.2 and t < 0.86 else 48.0
	sun.rotation_degrees = Vector3(-el, az, 0.0)
	night_amount = 1.0 - smoothstep(0.20, 0.29, t) if t < 0.5 else smoothstep(0.79, 0.88, t)
	RenderingServer.global_shader_parameter_set("night", night_amount)
	if Models.compat:
		RenderingServer.global_shader_parameter_set("split_light", 1.0 if sun.shadow_enabled else 0.0)
	RenderingServer.global_shader_parameter_set("amb_sky", sky)
	RenderingServer.global_shader_parameter_set("amb_ground", gnd)
	RenderingServer.global_shader_parameter_set("bg_top", Vector3(top.r, top.g, top.b))
	RenderingServer.global_shader_parameter_set("bg_bottom", Vector3(bot.r, bot.g, bot.b))
	RenderingServer.global_shader_parameter_set("city_time", city_time)
	var h := hour()
	RenderingServer.global_shader_parameter_set("clock_angles", Vector2(fmod(h, 12.0) / 12.0 * TAU, fmod(h, 1.0) * TAU))
	RenderingServer.global_shader_parameter_set("wind", Vector4(0.8, 0.6, wind, 0.0))
	RenderingServer.global_shader_parameter_set("wet", wet)
	if is_night() != _was_night:
		_was_night = is_night()
		phase_changed.emit(_was_night)
