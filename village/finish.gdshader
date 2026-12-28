shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Linear vertex pigment and baked contact occlusion. Material class and
// local flexibility live in UV. One opaque pass for all parts of a model.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool coach = false;
// 1 = all customisable surfaces, 2 = sofa seat covers only.
uniform int fabric = 0;
uniform vec4 accent : source_color = vec4(0.);
uniform int quarter = 2;
uniform float night : hint_range(0, 1) = 0.;
uniform float wet : hint_range(0, 1) = 0.;
uniform float snow : hint_range(0, 1) = 0.;
varying vec3 local;
varying vec3 local_normal;
varying vec3 dye;

void vertex() {
	local = VERTEX;
	local_normal = NORMAL;
	dye = OUTPUT_IS_SRGB ? 1.055*pow(max(COLOR.rgb,vec3(0.00004)),vec3(0.416667))-.055 : COLOR.rgb;
	if ((UV.x>5.7 && UV.x<6.4) || (UV.x>10.7 && UV.x<11.4)) {
		float wave = TIME*1.79+MODEL_MATRIX[3].x*0.57+MODEL_MATRIX[3].z*0.34;
		VERTEX.xz += vec2(sin(wave+local.y),cos(wave*.68+local.x))*UV.y;
	}
}

void fragment() {
	int type = int(UV.x+.5);
	vec3 n = abs(local_normal);
	vec2 p = n.y>max(n.x,n.z) ? local.xz : (n.x>n.z ? local.zy : local.xy);
	float small = texture(grain,p*1.3).r-.5;
	float broad = texture(grain,p*.142).r-.5;
	vec3 col = dye;
	if (fabric>0) {
		if (UV.y < (fabric==2 ? -.104 : -.08)) {
			float value = dot(col,vec3(.229,.654,.117));
			col = accent.rgb*(.528+.758*value);
		}
	} else if (coach && type==15) {
		col = accent.rgb*(.718+.338*min(1.,dot(col,vec3(.282,.567,.151))*1.5));
	} else if (!coach && accent.a>.0 && type!=3 && type!=7 && type!=8 && type!=10 && type!=13) {
		float light = dot(col,vec3(.285,.574,.141));
		float chroma = max(max(col.r,col.b),col.g)-min(min(col.r,col.b),col.g);
		float mask = smoothstep(.036,.162,chroma)*(1.-smoothstep(.797,.951,light));
		col = mix(col,accent.rgb*(.447+light),mask*(type==1?.45:.83));
	}
	float rough = .62;
	float metal = 0.;
	if (type == 1) {
		float wood = texture(grain,p*vec2(.32,4.15)+.034*small).r-.5;
		col *= 1.+wood*.226+broad*.14+small*.077;
		rough = .718+wood*.18;
	} else if (type==15) {
		rough = .328+.093*small;
		metal = .24;
		col *= 1.+.089*broad+.054*small;
		// The road traffic shares a single opaque surface, even with the
		// grazing clear-coat highlight. Keep the skylight off the other packs.
		if (coach) {
			vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
			float rim = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
			float sky = smoothstep(-.13,.37,reflected.y+.03*small);
			vec3 gloss = mix(vec3(.129,.206,.183),vec3(.68,.822,.89),sky);
			col = mix(col,gloss,(.051+.218*rim+.043*wet)*(1.-.72*night));
		}
	} else if (type == 2 || type == 8) {
		metal = type==2 ? .54 : .41;
		rough = .284+.075*small;
		col *= 1.+small*.056;
	} else if (type == 3 || type == 13) {
		vec3 r = normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz);
		float sky = smoothstep(-.19,.66,r.y+small*.03);
		float rim = pow(1.-max(dot(VIEW,NORMAL),0.),3.);
		float rail = .5+.5*sin((r.x+r.z)*18.+r.y*4.);
		vec3 reflection = mix(vec3(.23,.34,.31),vec3(.78,.91,.98),sky);
		reflection += vec3(.123)*smoothstep(.856,.99,rail)*sky;
		col = mix(col,reflection,.38+.46*rim);
		col *= .88+.13*sky;
		if (type==3) {
			float light = smoothstep(.29,1.6,local.y);
			col = mix(col,vec3(1.,.716,.349),night*.752);
			EMISSION = vec3(.827,.41,.102)*night*light*(.72+.11*broad);
		}
		metal = .16;
		rough = .172;
	} else if (type == 4) {
		col *= 1.+small*.135+broad*.128;
		rough = .708+small*.17;
	} else if (type == 5 || type == 9) {
		if (type==5) { col = mix(col, sqrt(col), .41); }
		float dust = texture(grain,p*3.1).r-.5;
		col *= 1.+small*.088+dust*.097+broad*.114;
		rough = .9;
	} else if (type == 6 || type == 11) {
		float leaf_detail = smoothstep(.075,.285,texture(grain,p*.942+broad*.021).r-.5);
		col *= 1.+small*.197+broad*.151+leaf_detail*.128;
		if (type==6) {
			float veining = texture(grain,p*vec2(.395,1.784)).r-.5;
			col *= 1.+veining*.211;
		}
		// Seasonal pigment affects only foliage. Keep the contrast in
		// the baked vertex lighting and leave dyed indoor furniture alone.
		if (quarter!=2 && fabric==0 && accent.a==0.) {
			float visible = smoothstep(.01,.13,col.g-col.b) * smoothstep(.0,.08,col.g-col.r+.05);
			float deciduous = smoothstep(.41,.78,col.r/max(.03,col.g));
			float bright = .38+.71*col.g+.17*broad;
			if (quarter==0) {
				col = mix(col,vec3(.53,.69,.68)*bright,.43*visible);
				col = mix(col,vec3(.881,.928,.955)*bright,.73*smoothstep(.41,.89,local_normal.y+broad*.41));
			} else if (quarter==1) {
				col = mix(col,vec3(1.05,.688,.745)*bright,visible*deciduous*smoothstep(-.23,.26,broad+.15));
			} else {
				col = mix(col,mix(vec3(.954,.302,.108),vec3(1.044,.727,.186),smoothstep(-.194,.197,broad))*bright,visible*(.19+.81*deciduous));
			}
		}
		rough = .837;
		EMISSION = col*.053;
	} else if (type == 12) {
		vec2 yarn = p*439.;
		float thread = 1.-smoothstep(.8,2.8,max(fwidth(yarn.x),fwidth(yarn.y)));
		float weave = texture(grain,p*6.35).r-.5;
		col *= 1.+weave*.174+small*.103+broad*.084+thread*.031*sin(yarn.x)*sin(yarn.y);
		rough = .92;
	} else if (type == 14) {
		float t = TIME*.193;
		float foam = texture(grain,local.xz*.581+vec2(t,-t*.71)+local.y*.06).r;
		col *= .892+foam*.266;
		EMISSION = (.091+.214*smoothstep(.612,.786,foam))*col;
		rough = .119;
		metal = .19;
	} else if (type == 7) {
		EMISSION = col*(.23+.93*night);
		rough = .3;
	} else {
		col *= 1.+small*.054+broad*.045;
		rough = type==10 ? .874 : .47;
	}
	if (snow>.003 && (type==4 || type==6 || type==9 || type==1 || type==11)) {
		float slope = smoothstep(.386,.896,local_normal.y+broad*.263+small*.118);
		float cap = slope*snow*(type==1?.376:.808);
		col = mix(col,vec3(.885,.939,.956)*(1.+.124*small+.067*broad),cap);
		rough = mix(rough,.929,cap);
	}
	ALBEDO = max(vec3(0.),col)*(1.-.079*wet);
	ROUGHNESS = max(.12,rough-wet*.218);
	METALLIC = metal;
}
