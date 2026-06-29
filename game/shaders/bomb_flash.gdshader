shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float strength = 0.85;

void fragment() {
	vec4 source = texture(screen_texture, SCREEN_UV);
	float grey = dot(source.rgb, vec3(0.299, 0.587, 0.114));
	vec3 desaturated = mix(source.rgb, vec3(grey), 0.85);
	vec3 lifted = mix(desaturated, vec3(1.0), strength * 0.55);
	COLOR = vec4(lifted, source.a);
}
