shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// 程序化城市玻璃幕墙：世界空间网格 + 零星暖黄窗灯（无贴图，核显友好）

uniform vec3 glass_color : source_color = vec3(0.17, 0.21, 0.27);
uniform vec3 roof_color : source_color = vec3(0.11, 0.12, 0.14);
uniform vec3 window_dark : source_color = vec3(0.05, 0.07, 0.10);
uniform vec3 window_lit : source_color = vec3(1.0, 0.72, 0.36);
uniform float floor_height = 3.6;
uniform float bay_width = 2.8;
uniform float lit_probability = 0.14;
uniform float lit_emission = 0.9;

varying vec3 wpos;
varying vec3 wnrm;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(wnrm);
	float vertical = 1.0 - abs(n.y);

	// 立面选择世界坐标：朝 X 的面用 z 做横向，朝 Z 的面用 x
	float u = abs(n.x) > abs(n.z) ? wpos.z : wpos.x;
	float b = u / bay_width;
	float f = wpos.y / floor_height;
	vec2 cell = vec2(floor(b), floor(f));
	vec2 uv = vec2(fract(b), fract(f));

	// 窗格：横向/纵向留出窗框
	float mx = smoothstep(0.10, 0.16, uv.x) * (1.0 - smoothstep(0.84, 0.90, uv.x));
	float my = smoothstep(0.22, 0.30, uv.y) * (1.0 - smoothstep(0.82, 0.90, uv.y));
	float pane = mx * my * step(0.5, vertical);

	// 每个街区格子一个随机数：低概率亮灯
	float bid = floor((wpos.x + wpos.z) * 0.02);
	float r = hash21(cell + vec2(bid * 1.7, bid * 2.9));
	float lit = step(1.0 - lit_probability, r) * pane;

	vec3 facade = mix(roof_color, glass_color, vertical);
	vec3 col = mix(facade * 0.7, window_dark, pane * 0.8);
	ALBEDO = col;
	METALLIC = mix(0.15, 0.7, vertical);
	ROUGHNESS = mix(0.85, 0.2, vertical);
	EMISSION = window_lit * lit * lit_emission;
}
