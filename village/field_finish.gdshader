shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Work sites move relative to the floating origin. Material coordinates
// belong to the mesh so the wear, grout and rows travel with each set.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 base : source_color;
uniform sampler2D crushed : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap;
uniform sampler2D turf : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D timber : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int soil;
uniform float wet;
uniform float snow;
varying vec3 point;
varying float stripe;

void vertex() {
	point = VERTEX;
	stripe = COLOR.r;
	if (soil==9) {
		float id = float(INSTANCE_ID);
		point.xz += vec2(mod(id,12.),-floor(id/12.));
	}
	if (soil==8) {
		float phase = 3.87*float(INSTANCE_ID);
		VERTEX.y += .095*sin(phase)*UV.y;
		VERTEX.xz += vec2(.084*cos(phase*.73),.047*sin(phase*.617))*UV.y;
		stripe *= .93+.183*sin(phase);
		float wind = TIME*1.94+MODEL_MATRIX[3].x*.78+MODEL_MATRIX[3].z*.47;
		VERTEX.xz += vec2(sin(wind),.66*cos(wind*1.3))*UV.y*UV.y*.048;
	}
}
float weathered(vec2 p) { return texture(grain,p).r-.5; }

// Exact coverage of a thin pair of tile joints inside this pixel. Sampling
// the joint at a single point makes it break into dots on a sloped view.
float joint(vec2 delta, vec2 half_pixel, float radius) {
	vec2 span = min(delta+half_pixel,vec2(radius))-max(delta-half_pixel,vec2(-radius));
	vec2 c = clamp(span/(half_pixel*2.),vec2(0.),vec2(1.));
	return c.x+c.y-c.x*c.y;
}

void fragment() {
	vec2 p = point.xz;
	float mottled = weathered(p*.068);
	float grit = weathered(p*.813);
	float speckle = weathered(p*2.411);
	float weather = wet;
	vec3 tint = base.rgb;
	float gloss = .91;
	if (soil==0 || soil==1) {
		// Broken joint brick, or a large board-cast concrete slab.
		vec2 size = soil==0 ? vec2(.469,.245) : vec2(2.09,2.18);
		vec2 uv = p/size;
		if (soil==0) { uv.x += mod(floor(uv.y),2.)*.5; }
		vec2 dist = min(fract(uv),1.-fract(uv))*size;
		float fade = 1.-smoothstep(.016,.143,max(fwidth(p.x),fwidth(p.y)));
		vec2 spread = max(vec2(.0036),fwidth(p)*.54);
		vec2 offset = abs(dist+vec2(.0021*speckle));
		float grout = joint(offset,spread,.0055)*fade;
		float bevel = (joint(offset,spread,.017)-joint(offset,spread,.008))*fade;
		float variance = fract(52.982*fract(dot(floor(uv),vec2(.06711056,.00583715))))-.5;
		tint *= 1.+variance*fade*(soil==0?.129:.066)-grout*.287+bevel*.083;
		tint *= 1.+grit*.155+mottled*.197+speckle*.063;
		vec4 clay = texture(mineral,p*.47);
		tint *= 1.+.471*(clay.b-.5)+.101*(clay.a-.5);
		gloss = .81;
	} else if (soil==2) {
		float worn = weathered(p*vec2(.116,.024))-.19*grit;
		float track = 1.-smoothstep(.031,.44,abs(abs(p.x)-1.08));
		tint *= 1.+grit*.222+mottled*.161+speckle*.17+worn*.09-track*.061;
		vec4 rock = texture(crushed,p*.265);
		tint *= 1.+.824*(rock.b-.5);
		gloss = .765-track*.07+.159*(rock.b-.5);
	} else if (soil==3) {
		float seed = weathered(p*.209+grit*.007);
		tint *= vec3(1.04,.975,.91)+vec3(.44,.28,.19)*seed;
		vec4 blades = texture(turf,p*.346);
		tint *= 1.+grit*.158+speckle*.141+mottled*.168+.548*(blades.b-.451);
	} else if (soil==4) {
		float sand = weathered(p*vec2(.083,.071)+mottled*.019);
		tint *= 1.+.182*grit+speckle*.18+mottled*.164+.315*sand;
	} else if (soil==5) {
		float t = TIME*.046;
		float v = weathered(p*vec2(.117,.239)+vec2(t,-t*.64));
		float crest = weathered(p*vec2(.197,.47)+vec2(-t*.81,.136*t)+v*.063);
		float glint = smoothstep(.224,.414,crest+v*.54);
		tint *= 1.+mottled*.299+v*.167+crest*.133;
		tint = mix(tint,vec3(.755,.941,.914),.528*glint);
		EMISSION = tint*(.041+.128*glint);
		gloss = .214;
		METALLIC = .13;
		weather = 0.;
	} else if (soil==6 || soil==7) {
		float ice = weathered(p*vec2(.186,.65));
		tint *= 1.+ice*.121+mottled*.067+grit*.119+speckle*.079;
		tint *= .824+.176*stripe;
		gloss = soil==6?.904:.237;
	} else if (soil==8 || soil==9) {
		tint *= .671+.381*stripe+.146*point.y;
		tint *= 1.+speckle*.094+grit*.179+mottled*.322;
		if (soil==9) { tint *= 1.+.273*weathered(p*.271); }
		EMISSION = tint*.064;
	} else if (soil==11 || soil==12) {
		float board = floor(p.y/.316);
		float phase = soil==12 ? board : 0.;
		vec4 wood = texture(timber,p*vec2(.558,.832)+fract(phase*vec2(.219,.523)));
		tint *= 1.+(wood.b-.5)*.64+.178*mottled+.109*speckle;
		if (soil==12) {
			float aa = clamp(.53*fwidth(p.y),.001,.069);
			float seam = .158-abs(mod(p.y,.316)-.158);
			float gap = (1.-smoothstep(.008-aa,.008+aa,seam))*(1.-smoothstep(.016,.079,aa));
			float bright = fract(board*.21737)-.5;
			tint *= 1.-.41*gap+.134*bright*(1.-smoothstep(.07,.16,aa));
			vec2 stud = vec2(mod(p.x+1.21,2.42)-1.21,seam-.052);
			tint *= 1.-.46*(1.-smoothstep(.012-aa,.022+aa,length(stud)))*(1.-smoothstep(.014,.038,aa));
		}
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(wood.r-.5,0.,wood.g-.5)*.641);
		gloss = .718;
	} else {
		// Ridge colors encode distance and sun-facing grass.
		tint *= COLOR.rgb*(1.+mottled*.108+grit*.058);
	}
	if (soil<=4 || soil==10) {
		tint = mix(tint,vec3(.817,.904,.933)*(1.+grit*.089),snow*(soil==2?.345:.67));
	}
	ALBEDO = tint*(1.-weather*.109);
	ROUGHNESS = max(.11,gloss-max(.0,.267+.12*mottled)*weather);
}
