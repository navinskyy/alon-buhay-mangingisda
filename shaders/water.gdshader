shader_type canvas_item;
// Animated pixel-art water for a whole region, drawn over the baked sea floor.
// The sprite's texture is a data map from tools/art/bake_region.py:
//   R = signed distance to the shore (0.5 = shore, above 0.5 = water), 64 px per 0.5
//   G = fresh water (pond)   B = deep sea
// Every effect is computed per texture pixel, so it stays crisp at any zoom.

uniform vec4 shallow_color : source_color = vec4(0.50, 0.88, 0.84, 1.0);
uniform vec4 reef_color : source_color = vec4(0.25, 0.70, 0.75, 1.0);
uniform vec4 mid_color : source_color = vec4(0.11, 0.54, 0.60, 1.0);
uniform vec4 deep_color : source_color = vec4(0.08, 0.38, 0.48, 1.0);
uniform vec4 abyss_color : source_color = vec4(0.05, 0.25, 0.34, 1.0);
uniform vec4 fresh_shallow : source_color = vec4(0.36, 0.62, 0.50, 1.0);
uniform vec4 fresh_deep : source_color = vec4(0.18, 0.40, 0.33, 1.0);
uniform vec4 foam_color : source_color = vec4(0.93, 0.99, 0.97, 1.0);
uniform vec4 sparkle_color : source_color = vec4(1.0, 1.0, 0.92, 1.0);
/// 0 = calm, 1 = normal, 2 = stormy. Set by the weather.
uniform float roughness : hint_range(0.0, 2.0) = 1.0;
/// How much the sun glints on the water (lower at night and in rain).
uniform float sparkle : hint_range(0.0, 1.0) = 1.0;
/// How clear the shallows are (lower makes the sea floor harder to see).
uniform float clarity : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	// 4x4 Bayer matrix, row-major.
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return m[i] / 16.0;
}

// On land: waves washing up the sand (sea only).
vec4 land_swash(vec2 px, float sd, float fresh, float n, float t) {
	float reach = (2.0 + 1.8 * sin(t * 0.8 + px.x * 0.035 + n * 1.5)) * (0.6 + roughness * 0.5);
	if (fresh < 0.5 && -sd < reach) {
		float edge = reach + sd;
		return edge < 1.0 ? vec4(foam_color.rgb, 0.85) : vec4(shallow_color.rgb, 0.45);
	}
	return vec4(0.0);
}

vec4 water(vec2 px, float sd, float fresh, float deep, float n, float dither, float t) {
	vec3 col;
	float alpha;
	if (fresh > 0.5) {
		float d = clamp(sd / 14.0 + dither * 0.35, 0.0, 1.0);
		col = mix(fresh_shallow.rgb, fresh_deep.rgb, step(0.5, d));
		alpha = mix(0.55, 0.92, d);
		// Slow ripples.
		float r = sin(px.x * 0.31 + sin(px.y * 0.17 + t * 0.7) * 1.6 + t * 0.9);
		if (r > 0.965 && mod(px.y, 3.0) < 1.0) {
			col = mix(col, foam_color.rgb, 0.45);
		}
	} else {
		float depth = clamp(sd / 80.0 + deep * 0.55 + (n - 0.5) * 0.08 + dither * 0.16, 0.0, 1.0);
		if (depth < 0.12) {
			col = shallow_color.rgb;
		} else if (depth < 0.32) {
			col = reef_color.rgb;
		} else if (depth < 0.58) {
			col = mid_color.rgb;
		} else if (depth < 0.85) {
			col = deep_color.rgb;
		} else {
			col = abyss_color.rgb;
		}
		alpha = mix(0.42, 1.0, smoothstep(0.0, 0.6, depth));
		alpha = mix(1.0, alpha, clarity);

		// Caustic light in the shallows.
		float c = sin(px.x * 0.21 + t * 1.3 + sin(px.y * 0.13 - t)) * sin(px.y * 0.19 - t * 1.1 + sin(px.x * 0.11));
		if (depth < 0.4 && c > 0.72) {
			col = mix(col, foam_color.rgb, 0.22 * (1.0 - depth / 0.4));
		}
		// Swell: wavy highlight lines that drift across the sea.
		float swell = sin(px.y * 0.42 + sin(px.x * 0.06 + t * 0.55) * 2.4 - t * 1.6 * (0.6 + roughness * 0.4));
		float patchy = sin(px.x * 0.045 + t * 0.3) * sin(px.y * 0.07 - t * 0.2);
		float thresh = 0.994 - roughness * 0.02;
		if (swell > thresh && patchy > 0.3 - roughness * 0.25 && hash(floor(px / vec2(4.0, 1.0)) + floor(t * 0.5)) > 0.45) {
			col = mix(col, foam_color.rgb, 0.35 + depth * 0.25);
			alpha = max(alpha, 0.9);
		}
		// Whitecaps in rough weather.
		if (roughness > 1.2 && depth > 0.5 && hash(floor(px / 3.0) + floor(t * 2.0)) > 1.0 - (roughness - 1.2) * 0.02) {
			col = foam_color.rgb;
			alpha = 1.0;
		}
		// Foam bands rolling in towards the beach.
		float band = fract((sd + t * 5.0 * (0.7 + roughness * 0.3)) / 15.0);
		float near = 1.0 - clamp(sd / 20.0, 0.0, 1.0);
		if (band < 0.11 * near * (0.6 + roughness * 0.4) && hash(floor(px / 2.0)) < 0.85) {
			col = foam_color.rgb;
			alpha = 0.9;
		}
		// Steady foam line at the shore.
		if (sd < 1.5 + (sin(t * 0.8 + px.x * 0.035 + n * 1.5) + 1.0) * 0.6) {
			col = foam_color.rgb;
			alpha = 0.95;
		}
	}
	// Sun glints.
	if (hash(px + floor(t * 3.0)) > 0.9975 - sparkle * 0.0015 && sparkle > 0.05) {
		col = sparkle_color.rgb;
		alpha = 1.0;
	}
	return vec4(col, alpha);
}

void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 px = floor(UV * size);
	vec4 data = texture(TEXTURE, (px + 0.5) / size);
	float sd = (data.r - 0.5) * 128.0;
	float fresh = data.g;
	float deep = data.b;
	float t = TIME;
	float n = hash(floor(px / 6.0));
	float dither = bayer4(px) - 0.5;

	if (sd < 0.0) {
		COLOR = land_swash(px, sd, fresh, n, t);
	} else {
		COLOR = water(px, sd, fresh, deep, n, dither, t);
	}
}
