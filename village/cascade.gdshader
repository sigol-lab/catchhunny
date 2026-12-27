shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
	float t = TIME*.88;
	float x = local_point.x;
	VERTEX.z += .051*cos(6.3*x+3.51*t+VERTEX.y*1.63)+.044*cos(x*11.7-t*2.3+VERTEX.y*.74);
}

void fragment() {
	// Travel time falls off with the square root of the drop height.
	float h = clamp((3.55-local_point.y)/7.1,0.,1.);
	float u = sqrt(.07+h);
	float x = local_point.x;
	float wide = texture(grain,vec2(x*.327+.061*u,u*1.65-TIME*.436)).r;
	float fine = texture(grain,vec2(x*1.792+wide*.21,u*3.38-TIME*.96)).r;
	float white = smoothstep(.51,.86,fine*.48+wide*.64+.29*smoothstep(.74,1.,h));
	vec3 glass = mix(vec3(.115,.574,.707),vec3(.457,.784,.819),wide+.265*fine);
	ALBEDO = mix(glass,vec3(.871,.975,.947),white);
	EMISSION = ALBEDO*(.059+.146*white);
	ROUGHNESS = .319;
}
