shader_type canvas_item;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	// Field sheets contain opaque figures. Drop low-alpha backdrop spill,
	// then feather the remaining edge so it stays smooth at mobile scale.
	float coverage = smoothstep(0.75, 0.93, pixel.a);
	COLOR = vec4(pixel.rgb * tint.rgb, coverage * tint.a);
}
