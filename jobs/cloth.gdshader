shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Original glTF swatches, including the baked shadows under the welt and zip.
// 0 cotton, 1 rib knit, 2 indigo twill, 3 waxed leather, 4 rain shell.
uniform vec4 dye : source_color;
uniform int cut = 0;
uniform bool plain = false;
uniform vec3 weathering = vec3(0.); // water, road dirt, local hem height
varying vec3 pigment;
varying vec3 point;
varying vec3 axis;

void vertex() {
	point = VERTEX;
	axis = abs(NORMAL);
	pigment = OUTPUT_IS_SRGB ? 1.055*pow(max(COLOR.rgb,vec3(.00004)),vec3(.416667))-.055 : COLOR.rgb;
	if (plain) pigment = dye.rgb;
	else if (UV.y < -.001) {
		float strength = -UV.y/.115;
		pigment = dye.rgb * (OUTPUT_IS_SRGB ? strength : pow(strength,2.2));
	}
}

float hash21(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.103,.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x+q.y)*q.z);
}

void fragment() {
	int surface = plain ? 12 : int(UV.x+.5);
	vec2 p = axis.y > max(axis.x,axis.z) ? point.xz : (axis.x>axis.z ? point.zy : point.xy);
	if (plain && cut==1) p=UV*vec2(2.312,1.54);
	vec2 weave = p*vec2(425.,542.);
	float footprint = max(fwidth(weave.x),fwidth(weave.y));
	float fade = 1. - smoothstep(1.1,2.8,footprint);
	float coarse = 1. - smoothstep(3.,8.,footprint);
	vec3 col = pigment;
	ROUGHNESS = .52;
	METALLIC = 0.;
	if (surface==12) {
		// Cotton cross threads, chevron knit ridges and diagonals are band
		// limited separately so a distant pair will not glitter in motion.
		float grain = .04*sin(weave.x)+.028*cos(weave.y+sin(weave.x));
		ROUGHNESS = .86;
		RIM = .18;
		RIM_TINT = .74;
		if (cut==1) {
			float rib = cos(weave.x*.353);
			grain = .055*cos(weave.y*.79-abs(rib)*2.5);
			col *= 1.+.044*coarse*rib;
			RIM = .26;
		} else if (cut==2) {
			grain = .084*sin(dot(weave,vec2(.56,.61)))+.026*sin(weave.x);
			col = mix(col,vec3(.81,.89,.98),coarse*.022*(1.+sin(weave.y*.32)));
			ROUGHNESS = .91;
		} else if (cut==3) {
			grain = hash21(floor(p*179.))*.12-.06;
			RIM = .058;
			ROUGHNESS = .47+grain*fade;
		} else if (cut==4) {
			grain *= .31;
			ROUGHNESS = .34;
			RIM = .079;
		}
		col *= 1.+fade*grain;
	} else if (surface==10) {
		ROUGHNESS = .78;
	} else if (surface==2 || surface==8) {
		METALLIC = .44;
		ROUGHNESS = .29;
	} else if (surface==13 || surface==3) {
		ROUGHNESS = .14;
		col += .067*smoothstep(-.072,.08,point.y);
	}
	if (weathering.x+weathering.y>.001 && surface!=13 && surface!=3) {
		float fleck = hash21(floor(p*81.));
		float edge = (point.y-weathering.z)*4.2+.06*sin(40.*point.x)+.13*fleck;
		float stain = (1.-smoothstep(.02,.64,edge))*weathering.y;
		col = mix(col,vec3(.405,.271,.17),stain*(.67+.23*fleck*coarse));
		float wet = weathering.x*(.77+.19*axis.y+.04*fleck*coarse);
		ROUGHNESS = mix(ROUGHNESS,min(ROUGHNESS,.24),wet);
		col *= 1.-.21*wet;
	}
	ALBEDO = col;
}
