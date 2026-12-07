shader_type spatial;
render_mode unshaded;

uniform sampler2D turnaround : source_color, filter_linear_mipmap, repeat_disable;
varying vec4 projection;

void vertex() {
	projection = COLOR;
}

void fragment() {
	vec3 front = texture(turnaround, UV).rgb;
	vec3 side = texture(turnaround, UV2).rgb;
	vec3 rear = texture(turnaround, projection.rg).rgb;
	ALBEDO = mix(mix(front, rear, projection.b), side, projection.a);
}
