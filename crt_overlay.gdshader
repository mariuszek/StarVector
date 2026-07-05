shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float scanline_density : hint_range(100.0, 1000.0) = 400.0;
uniform float scanline_opacity : hint_range(0.0, 1.0) = 0.12;
uniform float vignette_intensity : hint_range(0.0, 2.0) = 0.35;
uniform float crt_curve : hint_range(0.0, 0.2) = 0.015;
uniform float scan_speed : hint_range(0.0, 10.0) = 0.5;

vec2 curve_uv(vec2 uv) {
	vec2 delta = uv - 0.5;
	float delta2 = dot(delta, delta);
	return 0.5 + delta * (1.0 + delta2 * crt_curve);
}

void fragment() {
	vec2 uv = curve_uv(SCREEN_UV);
	
	// Border cut off for CRT rounded edges
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
		return;
	}
	
	// Chromatic Aberration
	float shift = 0.0012;
	float r = texture(screen_texture, uv + vec2(-shift, 0.0)).r;
	float g = texture(screen_texture, uv).g;
	float b = texture(screen_texture, uv + vec2(shift, 0.0)).b;
	vec3 col = vec3(r, g, b);
	
	// Scanlines mask
	float scanline = sin(uv.y * scanline_density * 3.14159 * 2.0) * 0.5 + 0.5;
	col = mix(col, col * 0.75, scanline * scanline_opacity);
	
	// Slowly moving phosphor refresh bar
	float bar = sin(uv.y * 2.5 - TIME * scan_speed) * 0.5 + 0.5;
	col += vec3(0.0, 0.06, 0.08) * pow(bar, 30.0);
	
	// Vignette (dark corners)
	float vignette = uv.x * uv.y * (1.0 - uv.x) * (1.0 - uv.y);
	vignette = clamp(pow(16.0 * vignette, vignette_intensity), 0.0, 1.0);
	col *= vignette;
	
	COLOR = vec4(col, 1.0);
}
