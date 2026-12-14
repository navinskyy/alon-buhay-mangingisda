shader_type canvas_item;
// Gentle wind sway for plants. The top of the sprite leans; the base stays put.
// Each plant gets its own phase from its world position.

/// Maximum lean in pixels at the top of the sprite.
uniform float strength = 1.0;
/// Wind multiplier, set by WeatherManager (0.7 = still, 1 = breeze, 3 = storm).
global uniform float wind;
uniform float speed = 1.3;

void vertex() {
	float phase = MODEL_MATRIX[3].x * 0.05 + MODEL_MATRIX[3].y * 0.03;
	float top = 1.0 - UV.y;  // 1 at the top edge, 0 at the base
	float gust = sin(TIME * speed * (0.7 + wind * 0.3) + phase) + 0.4 * sin(TIME * 2.9 + phase * 2.0);
	VERTEX.x += gust * strength * wind * top;
}
