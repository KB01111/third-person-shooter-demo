shader_type spatial;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	float horizon = smoothstep(-0.4, 0.5, reflected.y);
	vec3 sky = mix(vec3(0.015, 0.035, 0.09), vec3(0.14, 0.53, 0.68), horizon);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float band = smoothstep(0.91, 0.99, sin(world.y * 2.4 + reflected.x * 6.0));
	ALBEDO = sky;
	EMISSION = sky * (0.26 + edge * 0.8 + band * 0.27);
	METALLIC = 0.38;
	ROUGHNESS = 0.16;
}
