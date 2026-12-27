shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// The whole garment shares one surface. Only marked cloth or leather takes
// colour. The dye weight already includes the contact shadow under stitches.
uniform vec4 dye : source_color;
varying vec3 pigment;
varying vec3 point;
varying vec3 axis;

void vertex() {
	point = VERTEX;
	axis = abs(NORMAL);
	pigment = OUTPUT_IS_SRGB ? 1.055*pow(max(COLOR.rgb,vec3(.00004)),vec3(.416667))-.055 : COLOR.rgb;
	if (UV.y < -.001) {
		float strength = -UV.y/.115;
		pigment = dye.rgb * (OUTPUT_IS_SRGB ? strength : pow(strength,2.2));
	}
}

void fragment() {
	int surface = int(UV.x+.5);
	vec2 p = axis.y > max(axis.x,axis.z) ? point.xz : (axis.x>axis.z ? point.zy : point.xy);
	vec2 weave = p*vec2(537.,701.);
	float fade = 1. - smoothstep(1.55,3.1,max(fwidth(weave.x),fwidth(weave.y)));
	vec3 col = pigment;
	ROUGHNESS = .52;
	METALLIC = 0.;
	if (surface==12) {
		// Fade both threads before they shimmer in motion.
		col *= 1. + fade*(.032*sin(weave.x)+.023*cos(weave.y+sin(weave.x)));
		ROUGHNESS = .88;
		RIM = .16;
		RIM_TINT = .79;
	} else if (surface==10) {
		ROUGHNESS = .78;
	} else if (surface==2 || surface==8) {
		METALLIC = .44;
		ROUGHNESS = .29;
	} else if (surface==13 || surface==3) {
		ROUGHNESS = .14;
		col += .067*smoothstep(-.072,.08,point.y);
	}
	ALBEDO = col;
}
