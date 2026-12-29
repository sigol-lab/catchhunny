shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain: repeat_enable, filter_linear_mipmap_anisotropic;
uniform int material = 0;
uniform vec4 pigment: source_color;
// Static lots can rebase as two different contracts open. Materials on
// shop fittings and doors use their local metres, not the scene origin.
uniform int projection = 0;
varying vec2 plot;
void vertex() {
	plot=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	if (projection==1) plot=VERTEX.xz;
	if (projection==2) plot=VERTEX.yx;
	if (projection==3) plot=VERTEX.xy;
	if (projection==4) plot=VERTEX.zx;
}
void fragment() {
	float grit=texture(grain,plot*.862).r;
	float blotch=texture(grain,plot*.153).r;
	float chips=texture(grain,plot*3.921).r;
	float stain=smoothstep(.43,.72,blotch+.064*grit);
	vec3 b = pigment.rgb;
	float seam=0.;
	float gloss=.81;
	if (material==1) {
		// Workshop concrete with score lines that taper at a distance.
		vec2 marks = abs(fract(plot*vec2(.24,.205))-.5);
		float d=min(marks.x,marks.y);
		seam=1.-smoothstep(.002,.006+fwidth(d),d);
		seam*=smoothstep(.041,.243,grit)*(1.-smoothstep(.002,.063,fwidth(d)));
		b*=.847+grit*.263;
		b=mix(b,vec3(.075,.061,.055),stain*stain*(projection==1?.183:.367));
		gloss=.779-.47*stain;
	} else if (material==2) {
		vec2 u=vec2(plot.x*.414,plot.y*3.716);
		u.x+=floor(u.y)*.269;
		float wood=texture(grain,plot*vec2(.43,7.91)).r;
		b*=.746+.368*wood+.154*texture(grain,floor(u)*.273).g;
		vec2 joint=abs(fract(u)-.5);
		seam=1.-smoothstep(.008,.025,min(joint.y,joint.x*5.));
		gloss=.75;
	} else if (material==3) {
		// Sawn timber. Pores follow a gently curved grain. Texture LOD
		// fades the fine stripes as the workbench leaves the camera.
		vec2 t=vec2(plot.x,plot.y+.016*blotch+.024*grit);
		float knot=texture(grain,t*vec2(.29,1.067)).r;
		float wood=texture(grain,t*vec2(.375,5.49)).r;
		float grain_width=texture(grain,t*vec2(.53,17.731)).g;
		b*=.573+.206*knot+.476*wood+.192*grain_width;
		b=mix(b,vec3(.13,.06,.033),smoothstep(.73,.91,knot)*.208);
		gloss=.516+.16*wood;
	} else if (material==4) {
		float sole=1.-smoothstep(.027,.032+fwidth(plot.x),abs(abs(plot.x)-1.071));
		b=mix(b,vec3(.173,.123,.098),stain*.472);
		b*=.801+.288*chips+.214*grit;
		b*=1.-.355*sole;
		gloss=.372+.271*grit;
	} else {
		b*=.58+.613*blotch+.221*grit;
		b=mix(b,vec3(.066,.064,.075),stain*.474);
		gloss-=.33*stain;
	}
	ALBEDO=b*(.906+.185*chips)*(1.-.42*seam);
	ROUGHNESS=clamp(gloss+.143*(grit-.5),.18,1.);
	SPECULAR=.37;
}