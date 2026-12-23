shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;

uniform vec3 path_vector;
uniform vec3 outward;
uniform float bend;
uniform float clock;
uniform float foam;
uniform float volume;
uniform vec2 limits;
varying flat float kind;
varying flat vec2 seed;
varying float opacity;
varying float travel;
varying float spin;

float hash21(vec2 p) {
	vec3 p3 = fract(p.xyx * vec3(.1031,.1030,.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(cell),hash21(cell+vec2(1,0)),f.x),
		mix(hash21(cell+vec2(0,1)),hash21(cell+vec2(1)),f.x),f.y);
}
vec3 arc(float t) {
	return path_vector*t+vec3(0.0,4.0*bend*t*(1.0-t),0.0);
}
vec3 tangent(float t) {
	return path_vector+vec3(0.0,4.0*bend*(1.0-2.0*t),0.0);
}
vec3 perp(vec3 n) {
	return normalize(cross(n,abs(n.y)<.97?vec3(0.,1.,0.):vec3(0.,0.,1.)));
}
vec2 projected(vec3 v,vec3 pos) {
	// Keep each streak tangent to the jet even looking along the barrel.
	vec2 xy = v.xy - v.z*pos.xy/min(-.002,pos.z);
	return xy/max(.00005,length(xy));
}

void vertex() {
	kind = VERTEX.z;
	seed = VERTEX.xy;
	float a = seed.x;
	float b = seed.y;
	float r = hash21(seed*14.512);
	float m = hash21(seed*5.234);
	float distance_m = max(.01,length(path_vector)+bend*.45);
	float phase = clock*mix(10.6,6.8,foam)*sqrt(volume);
	vec2 q = UV*2.0-1.0;
	mat3 rot = mat3(MODELVIEW_MATRIX);
	float u = mix(limits.x,limits.y,UV.y);
	float angle = a*6.2831853;
	float gain = volume*min(1.,.17+distance_m*.72);
	float spread = gain*mix(.059,.213,foam)*min(1.48,.27+distance_m*.41);
	opacity = 1.;
	spin = 0.;
	vec3 pos;
	if(kind < 1.5) {
		// A conical translucent body with thinner turbulent filaments.
		float speed = phase*(.93+b*.16);
		float w = (u*distance_m-speed);
		float wave = sin(w*5.7+angle)*.63 + sin(w*12.3+b*10.)*.37;
		float radius = gain*mix(.021,.028,foam)*volume+spread*u*(.65+.35*u);
		float width = radius*(1.04+wave*.12);
		float drift = radius*u*wave*.17;
		if(kind>.5) {
			drift += radius*((a-.5)*1.9 + wave*(.041+.24*u));
			width *= .04+b*.18+foam*.043;
			opacity = (.54+.41*r)*(1.-u*.33);
		}
		pos = (MODELVIEW_MATRIX*vec4(arc(u),1.)).xyz;
		vec2 dir = projected(rot*tangent(u),pos);
		pos.xy += vec2(-dir.y,dir.x)*(width*q.x+drift);
		travel = w;
	} else {
		vec3 center;
		vec3 velocity;
		float span;
		float width;
		if(kind < 2.5) {
			u = fract(phase*(.72+.31*r)/max(1.3,distance_m)+b);
			vec3 fwd = normalize(tangent(u));
			vec3 side = perp(fwd);
			vec3 fan = cos(angle)*side+sin(angle)*cross(side,fwd);
			center = arc(u)+fan*u*(.33+m*1.84)*spread;
			center.y -= u*u*m*.055*gain;
			velocity = tangent(u);
			width = gain*(.003+.008*r+foam*.009)*(.6+u*.65);
			span = min(.12*gain,width*(3.2+10.7*m-foam*2.4));
			opacity = smoothstep(.035,.31,u)*(.41+.52*r);
			opacity *= step(limits.x,u)*step(u,limits.y);
		} else {
			// Outgoing spray and mist on an oriented disk. Droplets
			// move ballistically and age out as they fall back down.
			vec3 n = length(outward)>.5 ? normalize(outward) : vec3(0.,1.,0.);
			vec3 side = perp(n);
			vec3 fan = cos(angle)*side+sin(angle)*cross(side,n);
			float life = fract(clock*(2.76+2.1*r)+b);
			float size = gain*(.55+.8*m)*mix(1.0,.84,foam);
			vec3 d = fan*(.27+.39*r)*size+n*(.19+.48*b)*size;
			center = path_vector+n*.023*gain + d*life;
			center.y -= .485*size*life*life;
			velocity = d-vec3(0.,.97*size*life,0.);
			width = gain*(.004+.011*m+foam*.003);
			span = width*(1.5+2.69*r);
			opacity = (1.-life*life)*(.68+.31*r);
			opacity *= step(.999,limits.y)*step(.5,length(outward));
			if (kind>3.5) {
				center = path_vector+n*gain*.038+d*(life*.56);
				width = gain*(.085+.23*life+.041*m);
				span = width;
				opacity *= (.19+foam*.12);
				spin = clock*(.7+r)+angle;
			}
		}
		pos = (MODELVIEW_MATRIX*vec4(center,1.)).xyz;
		vec2 dir = projected(rot*velocity,pos);
		pos.xy += vec2(-dir.y,dir.x)*q.x*width+dir*q.y*span;
		travel = u;
	}
	VERTEX = pos;
}

void fragment() {
	vec2 q = UV*2.-1.;
	float alpha = opacity;
	float glint = seed.x;
	if (kind < 1.5) {
		float taper = 1.-smoothstep(.04,1.,abs(q.x));
		if (kind<.5) {
			float ridges = noise(vec2(q.x*9.5,travel*4.3));
			float fine = noise(vec2(q.x*28.,travel*11.));
			float froth = mix(ridges,fine,.37);
			alpha *= (taper*.63+.36)*(1.-smoothstep(.74,1.,abs(q.x)));
			alpha *= mix(.63,.91,foam)*(.48+froth);
			glint = smoothstep(.29,.78,froth);
		} else {
			float breakup = noise(vec2(travel*6.5,seed.x*18.));
			alpha *= taper*smoothstep(.08,.8,breakup)*.87;
			glint = .45+breakup*.64;
		}
	} else if (kind < 3.5) {
		alpha *= 1.-smoothstep(.04,1.,dot(q,q));
		glint = .52+.47*seed.y;
	} else {
		float variation = noise(q*3.33+spin);
		alpha *= (1.-smoothstep(.0,1.,length(q)))*(.4+.95*variation);
		glint = .45+.54*variation;
	}
	vec3 shade = mix(vec3(.125,.655,.938),vec3(.74,.905,.98),foam);
	vec3 tint = mix(shade,vec3(1.0),clamp(glint,.0,1.));
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	ALPHA = clamp(alpha,0.,1.);
}
