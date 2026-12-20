shader_type sky;

// The summer sky over the Adriatic: deep blue above, pale at the horizon, a
// soft glow around the sun. Simple on purpose: it is drawn behind everything,
// every frame, and the procedural sky of Godot costs a weak card several
// milliseconds.

uniform vec3 top : source_color = vec3(0.3, 0.55, 0.85);
uniform vec3 horizon : source_color = vec3(0.72, 0.84, 0.95);
uniform vec3 below : source_color = vec3(0.1, 0.3, 0.45);
uniform vec3 to_sun = vec3(0.0, 0.7, 0.7);

void sky() {
	float up = EYEDIR.y;
	vec3 colour = mix(horizon, top, sqrt(clamp(up, 0.0, 1.0)));
	colour = mix(colour, below, clamp(-up * 4.0, 0.0, 1.0));
	float sun = max(dot(EYEDIR, to_sun), 0.0);
	colour += vec3(1.0, 0.95, 0.85) * (pow(sun, 600.0) * 2.0 + pow(sun, 12.0) * 0.15);
	COLOR = colour;
}
