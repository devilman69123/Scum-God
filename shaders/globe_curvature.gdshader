shader_type canvas_item;

uniform float world_pixel_y = 0.0;
uniform float planet_height = 2048.0;
uniform float curvature = 0.22;

void fragment() {
	vec2 uv = UV;
	float t = world_pixel_y / planet_height;
	float lat = (t - 0.5) * 2.0;
	float squeeze = max(0.55, 1.0 - curvature * lat * lat);
	uv.x = (uv.x - 0.5) / squeeze + 0.5;
	if (uv.x < 0.0 || uv.x > 1.0) {
		COLOR = vec4(0.0, 0.0, 0.0, 0.0);
	} else {
		vec4 col = texture(TEXTURE, uv);
		float shade = 1.0 - abs(lat) * 0.12;
		COLOR = vec4(col.rgb * shade, col.a);
	}
}
