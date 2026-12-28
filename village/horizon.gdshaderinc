// The same day and night environment as the vehicle glazing. Sample in
// world direction so a rebased street and a shop window agree. These are
// filtered sky probes, not a second camera or a screen-space reflection.
uniform sampler2D sky_day : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D sky_night : source_color, repeat_enable, filter_linear_mipmap;
uniform float night : hint_range(0, 1) = 0.;

vec3 skyline(vec3 ray, float blur) {
	vec2 tc = vec2(.5+atan(ray.z, ray.x+.000001)/TAU, clamp(.5-asin(clamp(ray.y, -1., 1.))/PI, .007, .993));
	vec3 sky = textureLod(sky_day, tc, blur).rgb;
	if (night > .001) sky = mix(sky, textureLod(sky_night, tc, blur).rgb, night);
	return sky;
}

// One intermittent drop per irregular cell. Rings die before reaching a
// neighbouring cell. Filter below the pixel footprint at driving distance.
vec2 rain_ripple(vec2 p, float clock, float pixel) {
	vec2 q = p*1.783;
	vec2 grid = floor(q);
	float t = fract(52.982*fract(dot(grid, vec2(.06711056, .00583715))));
	float phase = fract(t*7.51 + clock*(.719+.38*t));
	vec2 delta = fract(q) - (.332+.336*fract(t*vec2(17.12, 31.08)));
	float dist = length(delta);
	float r = (dist-.471*phase)*29.;
	float amp = (1.-smoothstep(.009, .063, pixel))*(1.-smoothstep(.07, .588, phase));
	amp *= sin(r)*exp(-.44*r*r)*smoothstep(0., .03, dist);
	return delta*(amp*.069/max(.001,dist));
}

vec3 rain_sky(vec3 ray, float amount) {
	vec3 cloud = skyline(ray, 1.24+1.91*(1.-amount));
	// Grey overcast retains silhouette and suppresses fair-weather blue.
	float grey = dot(cloud, vec3(.232,.695,.073));
	return mix(cloud, grey*vec3(.776,.911,.984), .549);
}
