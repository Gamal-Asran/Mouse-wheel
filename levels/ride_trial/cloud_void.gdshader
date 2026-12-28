shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D cloud_noise : filter_linear_mipmap, repeat_enable;
uniform vec4 shadow_color : source_color = vec4(0.64, 0.67, 0.74, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.95, 0.94, 0.92, 1.0);
uniform float pattern_span = 110.0;
uniform vec2 pattern_offset = vec2(0.19, 0.37);
uniform vec2 drift = vec2(0.0014, 0.0005);
uniform float billow_height = 0.0;
uniform float patch_radius = 0.0;

varying vec2 noise_point;
varying vec2 world_xz;
varying float patch_distance;

float rounded_billow(vec2 point) {
	float body = texture(cloud_noise, point).r;
	float folds = texture(cloud_noise, point * 2.67 + vec2(0.41, 0.11)).r;
	return sqrt(smoothstep(0.25, 0.76, mix(body, folds, 0.19)));
}

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	noise_point = world_xz / pattern_span + pattern_offset + TIME * drift;
	patch_distance = length(VERTEX.xz);
	if (billow_height > 0.0) {
		VERTEX.y += rounded_billow(noise_point) * billow_height;
	}
}

void fragment() {
	float height = rounded_billow(noise_point);
	float slope_x = height - rounded_billow(noise_point + vec2(0.01, 0.0));
	float slope_z = height - rounded_billow(noise_point + vec2(0.0, 0.01));
	vec3 billow_normal = normalize(vec3(slope_x * 4.0, 1.0, slope_z * 4.0));
	vec3 light_direction = normalize(vec3(-0.62, 0.74, -0.25));
	float diffuse = dot(billow_normal, light_direction);
	float fiber = texture(cloud_noise, noise_point * 19.0).r - 0.5;

	float brightness = clamp(diffuse * 0.44 + height * 0.48 + fiber * 0.07, 0.0, 1.0);
	ALBEDO = mix(shadow_color.rgb, highlight_color.rgb, brightness);

	float camera_distance = distance(world_xz, CAMERA_POSITION_WORLD.xz);
	float alpha = 1.0 - smoothstep(850.0, 2800.0, camera_distance);
	if (patch_radius > 0.0) {
		float patch_fade = 1.0 - smoothstep(patch_radius * 0.53, patch_radius, patch_distance);
		alpha *= patch_fade * smoothstep(0.16, 0.58, height);
	}
	ALPHA = alpha;
}
