shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled;

// One sampled town panorama for the entire fleet. No reflection camera
// per vehicle, framebuffer copy, screen-space tracing or per-frame capture.
uniform sampler2D sky_day : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sky_night : source_color, filter_linear_mipmap, repeat_enable;
uniform float darkness = 0.;
uniform float rain = 0.;
uniform int kind = 0;    // basecoat, glazing, polished metal
varying vec3 point;
varying float shade;
varying float pane_height;

void vertex() {
	point = VERTEX;
	pane_height = UV2.y;
	shade = clamp(dot(COLOR.rgb,vec3(.299,.587,.114)),0.,1.);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 r = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float facing = clamp(dot(n,VIEW),0.,1.);
	float edge = pow(1.-facing,3.);
	// Slightly curved windscreen and gently crowned coachwork.
	float pane = kind==1 ? 1. : 0.;
	r += mat3(MODEL_MATRIX)*vec3(point.x*.053,point.y*.052,point.z*.031)*(.46+pane*.54);
	r.y += .12 + pane*(.098 + .171*pane_height);
	r = normalize(r);
	vec2 uv = vec2(.5+atan(r.z,r.x)/TAU,clamp(.5-asin(clamp(r.y,-1.,1.))/PI,.005,.995));
	float blur = (kind==0 ? 3.1 : (kind==1 ? 1.7 : 2.72)) - rain*.66;
	vec3 env = textureLod(sky_day,uv,blur).rgb;
	if (darkness>.001) {
		env = mix(env,textureLod(sky_night,uv,blur).rgb,darkness);
	}
	// Respect the existing fog at long range. A broken or open pane
	// removes its own highlight because the material is on the pane itself.
	float fade = 1.-smoothstep(18.,48.,length(VERTEX));
	float gleam = smoothstep(.42,.94,dot(env,vec3(.22,.67,.11)));
	if (kind==1) {
		vec3 tint = mix(vec3(.071,.176,.209),vec3(.052,.09,.134),darkness);
		float strip = smoothstep(.737,.994,pane_height);
		vec3 reflection = mix(tint,env*vec3(.81,.947,1.05),.46+.39*edge);
		ALBEDO = mix(reflection,vec3(.027,.094,.127),strip*.59);
		ALPHA = clamp(.299+.291*edge+.115*gleam+.18*strip+.042*rain,.26,.72)*(.74+.26*fade);
	} else {
		float intensity = kind==0 ? .083+.223*edge+.094*gleam : .229+.146*edge+.136*gleam;
		float occlusion = mix(.46,1.,sqrt(shade));
		ALBEDO = env*(1.08+.14*gleam);
		ALPHA = min(.56,intensity+rain*.049)*fade*occlusion*(1.-.38*darkness);
	}
}
