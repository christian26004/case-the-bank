shader_type canvas_item;

// Blurs, drains the colour from and darkens everything drawn under it, by strength
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 sharp = texture(screen_texture, SCREEN_UV).rgb;
	vec3 blurred = textureLod(screen_texture, SCREEN_UV, 3.0 * strength).rgb;
	vec3 color = mix(sharp, blurred, strength);
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(color, vec3(grey), 0.85 * strength);
	COLOR = vec4(color * (1.0 - 0.3 * strength), 1.0);
}
