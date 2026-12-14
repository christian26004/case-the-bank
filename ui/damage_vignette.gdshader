shader_type canvas_item;

// Red creeping in from the screen edges. At 0 there's none; at 1 it's thick and
// reaches well in from the corners.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.7, 0.0, 0.0, 1.0);

void fragment() {
	float from_centre = length(UV - 0.5) * 1.414;  // 0 in the middle, 1 in the corners
	float edge = smoothstep(0.75 - 0.4 * intensity, 1.0, from_centre);
	COLOR = vec4(tint.rgb, edge * intensity * 0.85);
}
