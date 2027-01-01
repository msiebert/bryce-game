extends Node3D
## Light for the whole yard, in two looks: a bright comic afternoon, or
## realistic twilight. Twilight: low warm key light, sky, hemisphere fill, fog
## and post-processing. Looks only; nothing here touches the game's rules.

const S = preload("res://scripts/shapes.gd")
const SKY := preload("res://shaders/twilight_sky.gdshader")

const INK := preload("res://shaders/ink.gdshader")

const DUSK_HAZE := Color(0.50, 0.40, 0.50)


var look := {}  # a season from Seasons.LOOKS, or empty for a plain afternoon


func _ready() -> void:
	_key_light()
	var world := WorldEnvironment.new()
	world.environment = environment(look)
	add_child(world)
	if S.comic:
		add_child(ink_lines())


func _key_light() -> void:
	var sun := DirectionalLight3D.new()
	# Low in the north-west: long shadows, and rim light on bugs facing north.
	sun.rotation_degrees = Vector3(-31, -128, 0)
	sun.light_color = Color(1.0, 0.83, 0.66)
	sun.light_energy = 1.6
	sun.light_specular = 0.6
	if S.comic:
		# Higher and stronger, so most of a bug is in the light band.
		sun.rotation_degrees = Vector3(-42, -140, 0)
		sun.light_color = Color(1.0, 0.9, 0.74)
		sun.light_energy = 1.75
		if look.has("sun"):
			sun.light_color = look.sun
			if look.snow > 0.0:
				sun.light_energy = 1.35  # snow is bright enough already
	sun.shadow_enabled = true
	sun.shadow_bias = 0.07
	sun.shadow_normal_bias = 2.0
	sun.shadow_blur = 0.6 if S.comic else 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 120.0
	sun.add_to_group("sun")
	# Full depth for tall casters: squashing the trees left speckled holes.
	sun.directional_shadow_pancake_size = 0.0
	add_child(sun)


## With the screen in quarters, far shadows are too small to miss.
static func share_shadows(tree: SceneTree, views: int) -> void:
	for sun in tree.get_nodes_in_group("sun"):
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if views > 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_max_distance = 65.0 if views > 2 else 120.0


## One quad that inks outlines for every camera that sees this world.
static func ink_lines() -> MeshInstance3D:
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	var paint := ShaderMaterial.new()
	paint.shader = INK
	paint.render_priority = -128
	quad.material_override = paint
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	return quad


static func environment(look := {}) -> Environment:
	var paint := ShaderMaterial.new()
	paint.shader = SKY
	paint.set_shader_parameter("noise_map", S.noise_map())
	var sky := Sky.new()
	sky.sky_material = paint
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky

	# Hemisphere fill: violet-blue from the sky, dim green off the lawn.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# Exponential fog that takes its colour from the sky behind it.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.0036
	env.fog_light_color = DUSK_HAZE
	env.fog_aerial_perspective = 0.75
	env.fog_sun_scatter = 0.12
	env.fog_sky_affect = 0.0

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0

	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 5.0
	env.ssao_power = 1.5
	env.ssao_light_affect = 0.4

	# The threshold sits above anything the sun can light, so only surfaces
	# that give off light bloom. See S.LAMP for the other half of this.
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 2.0
	env.glow_hdr_scale = 1.0
	env.glow_bloom = 0.0
	env.glow_intensity = 0.9
	env.glow_strength = 1.0
	if S.comic:
		_comic(env, paint, look)
	return env


static func _comic(env: Environment, paint: ShaderMaterial, look: Dictionary) -> void:
	var tints := {"zenith": Color(0.1, 0.33, 0.78), "middle": Color(0.3, 0.6, 0.95), "horizon": Color(0.78, 0.85, 0.95),
		"afterglow": Color(1.0, 0.8, 0.55), "ground": Color(0.3, 0.36, 0.42)}
	if look.has("sky"):
		var names := ["zenith", "middle", "horizon", "afterglow"]
		for i in 4:
			tints[names[i]] = look.sky[i]
	for tint in tints:
		paint.set_shader_parameter(tint, tints[tint])
	paint.set_shader_parameter("comic", 1.0)
	# Shadows are a color, not a darkness.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look.get("shade", Color(0.58, 0.58, 0.95))
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_light_color = look.get("haze", Color(0.62, 0.74, 0.95))
	env.fog_density = 0.0028
	env.fog_sun_scatter = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 3.0
	env.ssao_intensity = 2.0
	env.ssao_radius = 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.06
