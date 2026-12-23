shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled;

// The box is a bound on a plume, not a sprite. Both the eye ray and the
// wind field live in the hearth's own coordinates, including in an editor.
uniform sampler2D cells : filter_linear, repeat_enable;
uniform sampler2D wall_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float phase = 0.;
uniform float fuel = 1.;
uniform float steam = 0.;
uniform vec2 stream;
uniform float indoors = 0.;
varying vec3 enter;
varying vec3 ray;
varying flat float quality;
varying flat vec3 sizes;

void vertex() {
	mat4 local = inverse(MODELVIEW_MATRIX);
	enter = VERTEX + vec3(0.,.5,0.);
	ray = PROJECTION_MATRIX[3][3] == 0. ? VERTEX-local[3].xyz : -local[2].xyz;
	sizes = vec3(length(MODELVIEW_MATRIX[0].xyz),length(MODELVIEW_MATRIX[1].xyz),length(MODELVIEW_MATRIX[2].xyz));
	quality = smoothstep(6.,24.,length(MODELVIEW_MATRIX[3].xyz)/max(.52,sizes.x));
}

// The green channel stores the adjacent z slice. Hardware filtering provides
// four neighbours per channel and the mix completes a smooth 3D noise sample.
float turbulence(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.-2.*f);
	vec2 uv = (i.xz+vec2(37.,17.)*i.y+f.xz+.5)/128.;
	vec2 pair = textureLod(cells,uv,0.).rg;
	return mix(pair.x,pair.y,f.y);
}

void fragment() {
	vec3 rd = normalize(ray);
	vec3 box_t = (mix(vec3(-.5,0.,-.5),vec3(.5,1.,.5),step(vec3(0.),rd))-enter)/(rd+vec3(.000001));
	float reach = min(box_t.x,min(box_t.y,box_t.z));
	// Stop at the opaque surface of a log, stove door or vehicle. Compatibility
	// uses OpenGL clip depth. This also keeps flames inside the firebox.
	float z = textureLod(wall_depth,SCREEN_UV,0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		z = z*2.-1.;
	#endif
	vec4 wall = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float clear = max(0.,VERTEX.z-wall.z/wall.w);
	float z_factor = PROJECTION_MATRIX[3][3] == 0. ? length(VERTEX)/max(-VERTEX.z,.01) : 1.;
	reach = min(reach,clear*z_factor/length(rd*sizes));
	if (reach<=.0001) {discard;}
	float time = phase+TIME*mix(1.61,1.05,indoors);
	float pulse = .044*sin(4.6*time)+.028*cos(8.32*time)+.015*sin(12.2*time);
	float lit = smoothstep(.0,.061,fuel);
	float height = (.13+.87*pow(fuel,.63))*(1.+pulse-.29*steam);
	float spread = .45+.55*sqrt(fuel);
	float gust = .116+.058*sin(1.21*time)+.046*sin(2.81*time);
	vec2 lean = vec2(gust,-.058+.038*sin(1.59*time))*(1.-.89*indoors);
	float sway = .061*sin(4.639*time)+.028*sin(7.2*time);
	float steps = round(mix(26.,8.,quality));
	float step_size = reach / steps;
	vec3 ds = rd*step_size;
	vec3 p = enter+ds*.5;
	float path = step_size*length(rd*vec3(1.,2.02,1.));
	vec3 sum = vec3(0.);
	float opacity = 0.;
	for (int i=0; i<26; i++) {
		if (float(i)>=steps || opacity>.987) {break;}
		float y = p.y*mix(1.81,1.19,indoors);
		vec2 side = p.xz;
		float bottom = smoothstep(0.,.048,y+.012);
		float top = 1.-smoothstep(.77,1.,p.y);
		float wall_fade = 1.-smoothstep(.388,.499,max(abs(p.x),abs(p.z)));
		vec2 plume = side - lean*(y*.47+y*y*.48) - stream*(steam*y*.245);
		float r = length(plume);
		float hot_y = y/max(.044,height);
		vec3 wind = vec3(plume.x*7.7,y*2.38-time*1.68,plume.y*7.7)+phase;
		float fold = turbulence(wind+vec3(.23*sin(time),0.,.13));
		float wrinkle = turbulence(wind*2.182+vec3(9.3,time*.62,-2.6));
		float detail = turbulence(wind*4.273+vec3(-3.,time*.39,13.));
		float noise = fold*.515+wrinkle*.319+detail*.166;
		vec2 core = side-(lean + vec2(sway,-.041*cos(time*3.3)))*y*.68;
		core += vec2(fold-.5,wrinkle-.5)*(.072+.207*min(hot_y,1.));
		float damp = steam*clamp(.73-dot(core,stream)*2.46,.12,1.);
		float rad = length(core)/(spread*(1.-.22*damp));
		float field = 1.037 - hot_y*.908 - rad*3.17 + (noise-.5)*(1.69+1.04*min(1.,hot_y));
		field += .086*sin(20.*core.x+5.*hot_y+time*3.19)*sin(24.*core.y-time*2.73);
		float body = smoothstep(-.037,.063,field)*lit;
		float mantle = smoothstep(-.291,.095,field)*lit;
		float temp = clamp(.204+field*1.42+.306*(1.-hot_y)-.169*wrinkle,0.,1.);
		vec3 flame = mix(vec3(1.,.091,.018),vec3(1.32,.442,.029),smoothstep(.01,.39,temp));
		flame = mix(flame,vec3(1.31,.905,.235),smoothstep(.265,.73,temp));
		flame = mix(flame,vec3(1.42,1.221,.864),smoothstep(.64,.989,temp));
		float glow = (1.-smoothstep(.0,.413,abs(field)))*lit;
		float density = (body*(5.9+7.8*temp)+mantle*.97+glow*.277)*bottom*(1.-damp*.43);
		float soot = (1.-indoors)*lit*(.14+.045*fuel)*(1.-steam)*smoothstep(.36,1.,hot_y);
		float vapour = steam*1.29*smoothstep(.0,.19,y+.031);
		float swirls = turbulence(wind*.617+vec3(11.,time*.495,.6));
		float haze = smoothstep(.06,.69,.72+swirls*.52+(noise-.5)*1.58-r*(2.89-.52*y));
		float smoke = haze*(soot+vapour)*top;
		vec3 ash = mix(vec3(.364,.303,.29),vec3(.632,.601,.581),swirls);
		vec3 mist = mix(ash,vec3(.95,.963,1.),smoothstep(.0,.56,steam));
		float volume = density+smoke;
		vec3 emission = (flame*density+mist*smoke)/max(.0001,volume);
		float alpha = (1.-exp(-volume*path))*top*wall_fade;
		sum += (1.-opacity)*emission*alpha;
		opacity += (1.-opacity)*alpha;
		p += ds;
	}
	if(opacity<.002) {discard;}
	vec3 color = sum/max(opacity,.001);
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
	ALPHA = opacity;
}
