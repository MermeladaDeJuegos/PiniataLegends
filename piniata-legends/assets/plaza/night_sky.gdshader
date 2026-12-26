shader_type sky;

// Cielo nocturno estrellado con luna brillante (compatible con Godot Web / WebGL2).
uniform vec3 sky_top_color : source_color = vec3(0.02, 0.04, 0.11);
uniform vec3 sky_horizon_color : source_color = vec3(0.08, 0.10, 0.22);
uniform vec3 ground_color : source_color = vec3(0.03, 0.03, 0.06);
uniform vec3 moon_dir = vec3(0.45, 0.22, -0.86);
uniform vec3 moon_color : source_color = vec3(1.0, 0.96, 0.84);
uniform float star_density = 120.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = clamp(dir.y, 0.0, 1.0);
	vec3 col = mix(sky_horizon_color, sky_top_color, pow(up, 0.55));
	if (dir.y < 0.0) {
		col = mix(sky_horizon_color, ground_color, clamp(-dir.y * 4.0, 0.0, 1.0));
	}

	// Estrellas procedurales ligeras (sin bucles, aptas para WebGL2)
	if (dir.y > 0.03) {
		vec2 suv = vec2(atan(dir.x, dir.z) / 6.2831853 + 0.5, asin(clamp(dir.y, -1.0, 1.0)) / 1.5707963);
		vec2 grid = suv * vec2(star_density * 2.0, star_density);
		vec2 id = floor(grid);
		vec2 f = fract(grid) - 0.5;
		float rnd = hash21(id);
		if (rnd > 0.90) {
			vec2 offset = vec2(hash21(id + 7.1) - 0.5, hash21(id + 13.7) - 0.5) * 0.55;
			float d = length(f - offset);
			float size = mix(0.06, 0.16, fract(rnd * 37.0));
			float twinkle = 0.72 + 0.28 * sin(TIME * (1.8 + fract(rnd * 19.0) * 2.5) + rnd * 60.0);
			float star = smoothstep(size, 0.0, d) * smoothstep(0.03, 0.20, dir.y) * twinkle;
			vec3 star_tint = mix(vec3(0.84, 0.92, 1.0), vec3(1.0, 0.93, 0.78), fract(rnd * 11.0));
			col += star_tint * star * 1.85;
		}
	}

	// Luna y halo nocturno
	vec3 mdir = normalize(moon_dir);
	float mdot = dot(dir, mdir);
	float moon_disc = smoothstep(0.9942, 0.9960, mdot);
	float moon_halo = pow(max(mdot, 0.0), 36.0) * 0.42 + pow(max(mdot, 0.0), 6.0) * 0.10;
	col += moon_color * moon_halo;
	col = mix(col, moon_color * 1.35, moon_disc);

	COLOR = col;
}
