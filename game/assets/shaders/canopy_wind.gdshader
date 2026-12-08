shader_type canvas_item;

uniform int zone_count = 0;
uniform vec4 zones[10];
uniform float strength = 0.0022;
uniform vec2 player_uv = vec2(-1.0, -1.0);
uniform float player_reaction = 0.0;

void fragment() {
	vec2 displaced = UV;
	for (int i = 0; i < 10; i++) {
		if (i >= zone_count) {
			break;
		}
		vec4 zone = zones[i];
		vec2 relative = (UV - zone.xy) / max(zone.zw, vec2(0.0001));
		float canopy = 1.0 - smoothstep(0.54, 1.0, length(relative));
		float breeze = sin(TIME * 1.2 + zone.x * 31.0 + UV.y * 17.0);
		float nearby = 1.0 - smoothstep(0.02, 0.095, distance(player_uv, zone.xy));
		float push = sign(zone.x - player_uv.x) * nearby * player_reaction * 0.003;
		displaced.x += canopy * (breeze * strength + push);
	}
	COLOR = texture(TEXTURE, clamp(displaced, vec2(0.0), vec2(1.0)));
}
