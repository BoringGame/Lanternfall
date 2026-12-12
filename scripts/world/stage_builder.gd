class_name StageBuilder
extends RefCounted
## Builds the non-gameplay stage: sky and atmosphere, moonlight, the cinematic
## camera rig and the post-process fade. Gameplay wiring stays in Main.


static func build_environment(host: Node3D) -> WorldEnvironment:
	var env_node := WorldEnvironment.new()
	env_node.name = "WorldEnvironment"
	var e := Environment.new()

	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky.sky_material = sky_mat

	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.4, 0.47, 0.68)
	e.ambient_light_energy = 0.88
	e.ambient_light_sky_contribution = 0.0
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.2
	e.tonemap_white = 6.0

	e.glow_enabled = true
	e.glow_intensity = 1.0
	e.glow_strength = 1.05
	e.glow_bloom = 0.22
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	e.glow_hdr_threshold = 0.82

	e.ssao_enabled = true
	e.ssao_radius = 1.4
	e.ssao_intensity = 1.8
	e.ssao_power = 1.6
	e.ssil_enabled = true
	e.ssil_intensity = 0.8
	e.ssil_radius = 6.0

	e.fog_enabled = true
	e.fog_light_color = Color(0.2, 0.27, 0.44)
	e.fog_light_energy = 0.8
	e.fog_density = 0.0045
	e.fog_sky_affect = 0.3

	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.012
	e.volumetric_fog_albedo = Color(0.68, 0.75, 0.92)
	e.volumetric_fog_emission = Color(0.012, 0.016, 0.03)
	e.volumetric_fog_emission_energy = 1.0
	e.volumetric_fog_length = 90.0
	e.volumetric_fog_anisotropy = 0.35

	if OS.has_feature("mobile"):
		e.ssao_enabled = false
		e.ssil_enabled = false
		e.volumetric_fog_enabled = false
		e.glow_intensity = 0.75
		e.glow_bloom = 0.15

	e.adjustment_enabled = true
	e.adjustment_brightness = 1.0
	e.adjustment_contrast = 1.1
	e.adjustment_saturation = 1.02

	env_node.environment = e
	host.add_child(env_node)
	return env_node


static func build_lighting(host: Node3D) -> void:
	var moon := DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.rotation_degrees = Vector3(-42, 26, 0)
	moon.light_color = Color(0.66, 0.78, 1.0)
	moon.light_energy = 2.1
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 80.0
	moon.shadow_bias = 0.04
	moon.shadow_blur = 1.2
	moon.light_volumetric_fog_energy = 1.2
	host.add_child(moon)

	var rim := DirectionalLight3D.new()
	rim.name = "HorizonGlow"
	rim.rotation_degrees = Vector3(-6, -150, 0)
	rim.light_color = Color(1.0, 0.5, 0.28)
	rim.light_energy = 0.16
	rim.shadow_enabled = false
	host.add_child(rim)


static func build_camera(host: Node3D, target: Node3D) -> CameraRig:
	var rig := CameraRig.new()
	rig.name = "CameraRig"
	rig.target = target
	host.add_child(rig)
	# Keep the handheld drift alive while the tree is paused so pause / menus
	# still sit over a breathing scene instead of a frozen screenshot.
	rig.process_mode = Node.PROCESS_MODE_ALWAYS
	return rig


static func build_post(host: Node) -> void:
	var fade := CanvasLayer.new()
	fade.name = "PostProcess"
	fade.layer = 20
	host.add_child(fade)

	var rect := ColorRect.new()
	rect.name = "PostRect"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var post_mat := ShaderMaterial.new()
	post_mat.shader = load("res://shaders/post.gdshader")
	post_mat.set_shader_parameter("fade", 1.0)
	rect.material = post_mat
	fade.add_child(rect)

	var t := host.create_tween()
	t.tween_method(
		func(v: float) -> void: post_mat.set_shader_parameter("fade", v),
		1.0,
		0.0,
		2.8
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
