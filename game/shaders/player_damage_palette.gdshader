shader_type canvas_item;

uniform bool enabled = false;
uniform vec4 brown_color : source_color = vec4(0.78, 0.30, 0.05, 1.0);
uniform vec4 green_color : source_color = vec4(0.50, 0.82, 0.06, 1.0);
uniform vec4 orange_color : source_color = vec4(0.99, 0.60, 0.22, 1.0);
uniform float alpha = 1.0;

const vec3 SOURCE_SHADE = vec3(200.0 / 255.0, 76.0 / 255.0, 12.0 / 255.0);
const vec3 SOURCE_TUNIC = vec3(128.0 / 255.0, 208.0 / 255.0, 16.0 / 255.0);
const vec3 SOURCE_SKIN = vec3(252.0 / 255.0, 152.0 / 255.0, 56.0 / 255.0);

void fragment() {
	vec4 source = texture(TEXTURE, UV);
	if (!enabled || source.a <= 0.0) {
		COLOR = vec4(source.rgb, source.a * alpha);
	} else {
		float brown_distance = distance(source.rgb, SOURCE_SHADE);
		float green_distance = distance(source.rgb, SOURCE_TUNIC);
		float orange_distance = distance(source.rgb, SOURCE_SKIN);

		if (orange_distance <= brown_distance && orange_distance <= green_distance) {
			COLOR = vec4(orange_color.rgb, source.a * alpha);
		} else if (green_distance <= brown_distance) {
			COLOR = vec4(green_color.rgb, source.a * alpha);
		} else {
			COLOR = vec4(brown_color.rgb, source.a * alpha);
		}
	}
}
