shader_type spatial;
render_mode unshaded;
// A honey frame filling up (David: frames should look different as they
// fill). Bees store nectar from the top of the frame down; once it's thick
// enough they cap it, also from the top. The edges are ragged, cell by cell.

uniform sampler2D tex_empty : source_color, repeat_enable;
uniform sampler2D tex_nectar : source_color;
uniform sampler2D tex_capped : source_color;
uniform float fill = 0.0;     // how far down nectar reaches (0..1)
uniform float capped = 0.0;   // how far down the cappings reach (0..1)
uniform float seed = 0.0;     // per-frame variation
uniform float flip = 0.0;     // 1 = mirror the photo, so no two frames match
uniform vec4 tint : source_color = vec4(0.96, 0.96, 0.96, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.0) * 43758.5453);
}

// Value noise on a coarse grid of "cells".
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	if (flip > 0.5) {
		uv.x = 1.0 - uv.x;
	}
	// Ragged fill line: bees fill some cells before others, and the
	// middle of the frame (warmest, nearest the cluster) a little first.
	float n = noise(uv * vec2(22.0, 11.0)) * 0.16 + noise(uv * vec2(5.0, 3.0)) * 0.1;
	float arch = 0.08 * (1.0 - abs(uv.x - 0.5) * 2.0);
	float depth = uv.y - arch + n - 0.13;
	vec3 col = texture(tex_empty, uv * vec2(2.0, 1.0) + vec2(seed, 0.0)).rgb * 1.02;
	float f = fill * 1.25;
	float cp = capped * 1.25;
	if (depth < f) {
		col = texture(tex_nectar, uv).rgb;
	}
	if (depth < cp) {
		col = texture(tex_capped, uv).rgb;
	}
	ALBEDO = col * tint.rgb;
}
