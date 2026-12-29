shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D grain: repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool steamy = false;
varying vec2 q;
void vertex() { q = (MODEL_MATRIX*vec4(VERTEX,1.)).xz; }
void fragment() {
	vec2 drift=vec2(.023,-.039)*TIME;
	float a=texture(grain,q*.266+drift).r;
	float b=texture(grain,q*.716-drift*1.16).r;
	float n=abs(a+b-1.);
	float trace=(1.-smoothstep(.014,.043,n))*.11;
	vec3 base=steamy?vec3(.194,.42,.37):vec3(.046,.38,.465);
	ALBEDO=base*(.9+n*.271)+trace;
	NORMAL=normalize(NORMAL+vec3(.11*(a-.5),.056*(b-.5),.11*(b-a)));
	ROUGHNESS=.207;
	SPECULAR=.71;
	ALPHA=(steamy?.799:.604)+trace;
}