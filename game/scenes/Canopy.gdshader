shader_type canvas_item;
render_mode unshaded;

// Local origin is the root, even for a mirrored atlas region.
uniform vec2 eye;
uniform float clock;
uniform float lift;
uniform float breeze;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xy;
	// Keep this linear across the transparent margin below the pivot.
	float h = -VERTEX.y / 512.0;
	float phase = dot(root, vec2(0.011, 0.005));
	float gust = sin(phase + clock * 1.45) + 0.37 * sin(phase * 2.3 - clock * 2.1);
	// The crown moves faster than the ground. Feet never slide with the camera.
	vec2 lean = clamp((root - eye) / vec2(710.0, 520.0), vec2(-1.0), vec2(1.0));
	vec2 shift = lean * vec2(lift, lift * 0.42) + vec2(breeze * gust, 0.0);
	VERTEX.xy += h * shift * sign(vec2(MODEL_MATRIX[0].x, MODEL_MATRIX[1].y));
}
