shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D wood : repeat_enable, filter_linear_mipmap;
varying vec3 surface;
varying vec3 normal0;
varying vec3 pigment;
varying flat float family;
void vertex(){
	vec3 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	surface=VERTEX*size;
	normal0=NORMAL;
	pigment=OUTPUT_IS_SRGB?COLOR.rgb:pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	family=COLOR.a;
}
void fragment() {
	vec3 n=abs(normal0);
	vec2 pos=n.y>max(n.x,n.z)?surface.xz:(n.x>n.z?surface.zy:surface.xy);
	float coarse=texture(grain,pos*3.4).r-.5;
	float micro=texture(grain,pos*12.4).r-.5;
	vec3 col=pigment;
	float rough=.492;
	float metal=0.;
	float shine=.38;
	if(family<.19) {
		// Oiled end grain and a slight satin reflection on the rim.
		vec3 grain0=texture(wood,pos*vec2(1.38,3.76)).rgb;
		col*=.979+(grain0.b-.48)*.468+coarse*.164;
		rough=.617+.13*micro;
		NORMAL=normalize(NORMAL+vec3(grain0.xy-.5,0.)*.103);
	}else if(family<.39) {
		vec2 fiber=pos*627.;
		float line=(1.-smoothstep(.61,2.91,fwidth(fiber).y))*sin(fiber.x)*sin(fiber.y);
		col*=1.+.141*micro+.118*coarse+line*.049;
		rough=.899;
		shine=.176;
	}else if(family<.59){
		rough=.273+.078*coarse;
		metal=.587;
		col*=.997+micro*.077;
	}else if(family<.79) {
		col*=.959+.27*coarse+.079*micro;
		rough=.828;
		shine=.184;
	}else{
		// Ceramic glaze with fired pigment collecting along the lip.
		float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
		col*=1.+.11*rim+.057*coarse;
		rough=.322+micro*.068;
	}
	ALBEDO=col;
	SPECULAR=shine;
	METALLIC=metal;
	ROUGHNESS=rough;
}