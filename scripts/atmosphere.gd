extends Node3D
## Twilight for the whole yard: low warm key light, sky, hemisphere fill, fog
## and post-processing. Looks only; nothing here touches the game's rules.

const S = preload("res://scripts/shapes.gd")
const SKY := preload("res://shaders/twilight_sky.gdshader")

const DUSK_HAZE := Color(0.50, 0.40, 0.50)


func _ready() -> void:
	_key_light()
	var world := WorldEnvironment.new()
	world.environment = environment()
	add_child(world)


func _key_light() -> void:
	var sun := DirectionalLight3D.new()
	# Low in the north-west: long shadows, and rim light on bugs facing north.
	sun.rotation_degrees = Vector3(-31, -128, 0)
	sun.light_color = Color(1.0, 0.83, 0.66)
	sun.light_energy = 1.6
	sun.light_specular = 0.6
	sun.shadow_enabled = true
	sun.shadow_bias = 0.07
	sun.shadow_normal_bias = 2.0
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 120.0
	# Full depth for tall casters: squashing the trees left speckled holes.
	sun.directional_shadow_pancake_size = 0.0
	add_child(sun)


static func environment() -> Environment:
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
	return env
