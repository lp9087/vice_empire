shader_type canvas_item;

void fragment() {
	vec2 uv = UV;
	vec3 violet = vec3(0.39, 0.075, 0.60);
	vec3 plum = vec3(0.16, 0.055, 0.26);
	vec3 bg = mix(violet, plum, smoothstep(-0.2, 1.0, uv.x + uv.y * 0.24));
	float stripe = fract(uv.x * 7.0 + uv.y * 0.95);
	bg += vec3(0.045, 0.017, 0.060) * smoothstep(0.23, 0.84, uv.x) * step(0.55, stripe);
	bg += vec3(0.22, 0.0, 0.09) * pow(uv.x * (1.0 - uv.y), 2.0);
	COLOR.rgb = bg;
}
