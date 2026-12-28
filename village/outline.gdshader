shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_back, fog_disabled;
uniform sampler2D opaque_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 mark : source_color;
void fragment() {
	// The compatibility renderer also uses reverse depth in Godot 4.5.
	// Only shade the part behind an opaque object.
	float wall = textureLod(opaque_depth,SCREEN_UV,0.).r;
	if (wall<=FRAGCOORD.z+.00026) discard;
	float rim = pow(1.-abs(dot(NORMAL,VIEW)),1.5);
	ALBEDO = mix(mark.rgb,vec3(1.),rim*.71);
	ALPHA = .255+.54*rim;
}
