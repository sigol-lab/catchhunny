shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain: repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 p;
void vertex() { p=VERTEX; }
void fragment() {
	float rut = COLOR.r;
	float peat = texture(grain,p.xz*0.12).r;
	float grains = texture(grain,p.xz*2.4).r;
	float sheen = smoothstep(0.56,0.73,rut+0.16*peat);
	ALBEDO = mix(vec3(.258,.122,.055),vec3(.456,.281,.128),peat);
	ALBEDO *= .87+grains*.226;
	ALBEDO = mix(ALBEDO,vec3(.136,.083,.045),rut*.93);
	ALBEDO = mix(ALBEDO,vec3(.137,.176,.174),sheen*.62);
	ROUGHNESS = mix(.84,.24,rut*.79+sheen*.21);
	SPECULAR = .42+.284*sheen;
}
