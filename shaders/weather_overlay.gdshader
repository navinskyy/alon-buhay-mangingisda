shader_type canvas_item;
// Full-screen weather layer: drifting cloud shadows anchored to the world,
// slanted rain streaks, and lightning flashes. Drawn above the world, below the UI.

uniform float rain : hint_range(0.0, 1.0) = 0.0;
uniform float clouds : hint_range(0.0, 1.0) = 0.2;
uniform float wind = 1.0;
uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
/// Top-left of the view in world pixels (so cloud shadows stay put on the ground).
uniform vec2 world_offset = vec2(0.0);
/// The view size in world pixels.
uniform vec2 view_size = vec2(640.0, 360.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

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

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 13.0) * 0.15;
}

void fragment() {
	vec2 px = floor(UV * view_size);
	vec2 world = px + floor(world_offset);
	vec4 col = vec4(0.0);

	// Cloud shadows, dithered at the edges.
	vec2 drift = vec2(TIME * 5.0 * wind, TIME * 1.5);
	float n = fbm((world + drift) / 110.0);
	float cover = smoothstep(0.62 - clouds * 0.3, 0.72 - clouds * 0.25, n);
	float dither = hash(px) * 0.25;
	if (cover > 0.5 + dither - 0.12) {
		col = vec4(0.04, 0.06, 0.14, 0.17 * daylight * clouds);
	}

	// Rain: thin slanted streaks falling fast, in screen space.
	if (rain > 0.0) {
		float slant = 0.25 + 0.15 * wind;
		vec2 p = vec2(px.x + px.y * slant, px.y);
		float column = floor(p.x / 3.0);
		float speed = 330.0 + hash(vec2(column, 3.0)) * 120.0;
		float travel = p.y + TIME * speed + hash(vec2(column, 0.0)) * 500.0;
		float spacing = 70.0 + hash(vec2(column, 1.0)) * 90.0;
		float along = mod(travel, spacing);
		bool on = hash(vec2(column, floor(travel / spacing))) < rain * 0.6;
		if (on && along < 6.0 && mod(p.x, 3.0) < 1.0) {
			col = vec4(0.78, 0.85, 0.98, 0.5);
		}
		// Splash ticks on the ground.
		if (hash(px + floor(TIME * 12.0)) > 1.0 - rain * 0.003) {
			col = vec4(0.85, 0.9, 1.0, 0.6);
		}
	}

	// Lightning.
	if (flash > 0.0) {
		col.rgb = mix(col.rgb, vec3(0.95, 0.97, 1.0), flash);
		col.a = max(col.a, flash * 0.6);
	}
	COLOR = col;
}
