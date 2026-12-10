shader_type canvas_item;

uniform int zone_count = 0;
uniform vec4 zones[10];
uniform float strength = 0.0022;
uniform float wind = 0.35;
uniform vec2 player_uv = vec2(-1.0, -1.0);
uniform float player_reaction = 0.0;
uniform int scene_zone_count = 0;
uniform vec4 scene_zones[8];
// 0 water, 1 fire, 2 sky, 3 soft plants, 4 enclosed lanterns, 5 Wardstone glow.
uniform int scene_kinds[8];

void fragment() {
	vec2 displaced = UV;
	float fire_light = 0.0;
	float wardstone_light = 0.0;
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
		displaced.x -= canopy * ((wind + 0.35 * breeze) * strength + push);
	}
	for (int i = 0; i < 8; i++) {
		if (i >= scene_zone_count) {
			break;
		}
		vec4 zone = scene_zones[i];
		vec2 local = (UV - zone.xy) / zone.zw;
		float influence = 1.0 - smoothstep(0.45, 1.0, length(local));
		if (influence <= 0.0) {
			continue;
		}
		if (scene_kinds[i] == 0) {
			vec3 source = texture(TEXTURE, UV).rgb;
			float water = smoothstep(0.015, 0.11, min(source.g, source.b) - source.r);
			displaced += influence * water * vec2(sin(UV.y * 130.0 - TIME * 4.3), cos(UV.x * 96.0 + TIME * 3.0)) * 0.004;
		} else if (scene_kinds[i] == 1) {
			displaced.x += influence * sin(UV.y * 250.0 - TIME * 13.0) * 0.004;
			fire_light += influence * (0.045 + 0.025 * sin(TIME * 11.1) + 0.019 * cos(TIME * 17.0));
		} else if (scene_kinds[i] == 4) {
			fire_light += influence * (0.028 + 0.014 * sin(TIME * 7.1 + float(i)) + 0.008 * cos(TIME * 11.0));
		} else if (scene_kinds[i] == 5) {
			vec3 source = texture(TEXTURE, UV).rgb;
			float crystal = smoothstep(0.06, 0.3, min(source.g, source.b) - source.r);
			wardstone_light += influence * crystal * (0.12 + 0.10 * sin(TIME * 2.4 + local.y * 3.0));
		} else if (scene_kinds[i] == 2) {
			displaced.x += influence * sin(TIME * 0.21 + UV.y * 2.1) * 0.013;
		} else {
			displaced.x -= influence * (wind + 0.4 * sin(TIME * 1.9 + UV.x * 22.0)) * 0.004;
		}
	}
	vec4 art = texture(TEXTURE, clamp(displaced, vec2(0.0), vec2(1.0)));
	vec3 light = fire_light * vec3(1.0, 0.53, 0.13) + wardstone_light * vec3(0.22, 0.91, 0.78);
	COLOR = vec4(art.rgb + light, art.a);
}
