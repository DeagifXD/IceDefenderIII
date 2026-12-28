shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec2 lamps[256];
uniform vec2 radii[256];
uniform vec2 beams[256];
uniform int count;
uniform int steps;
uniform float clock;
uniform vec2 half_size;
uniform float visibility;
varying vec3 world_pos;

void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	float raw=textureLod(scene_depth, SCREEN_UV,0.).r;
	vec3 ndc=vec3(SCREEN_UV,raw)*2.-1.;
	vec4 hit=INV_VIEW_MATRIX*INV_PROJECTION_MATRIX*vec4(ndc,1.);
	vec3 surface=hit.xyz/hit.w;
	vec3 dir=normalize(world_pos-CAMERA_POSITION_WORLD);
	float dy=max(.2,-dir.y);
	float length_y=clamp(world_pos.y-surface.y,0.,2.48);
	vec3 stride=dir*length_y/(dy*float(steps));
	vec3 at=world_pos+stride*.5;
	vec3 color=vec3(0.);
	float trans=1.;
	vec2 wind=vec2(clock*.024,clock*.009);
	// Integrate density along the visible ray, stopping at the nearest solid surface.
	for(int j=0;j<steps;j++){
		vec3 field=textureLod(noise_tex,at.xz*vec2(.064,.091)-wind+at.y*.054,0.).rgb;
		vec2 p=at.xz+1.14*(field.gb-.5);
		vec3 curl=textureLod(noise_tex,p*vec2(.144,.218)+wind*.68+at.y*.075,0.).rgb;
		float n=field.r*.67+curl.b*.33;
		float altitude=1.13+.61*(field.g-.5);
		float width=.75+n*.67;
		float density=1.-smoothstep(.12,width,abs(at.y-altitude));
		density*=smoothstep(.14,.84,n)*1.36+.11;
		float edge=min(min(half_size.x+.6-abs(at.x),at.z+half_size.y+1.6),half_size.y*.45-at.z);
		density*=smoothstep(-.72,1.02,edge+(curl.g-.5)*1.63);
		float clear_dist=100.;
		for(int i=0;i<count;i++){
			vec2 offset=at.xz-lamps[i];
			float d=length(offset);
			float sweep=smoothstep(.84,.955,dot(offset,beams[i])/max(.01,d));
			clear_dist=min(clear_dist,d-mix(radii[i].x,radii[i].y,sweep));
		}
		density*=smoothstep(-.88,.65,clear_dist+(curl.r-.5)*1.18);
		float light=smoothstep(-.35,1.29,at.y-altitude+.46*field.b-.14);
		vec3 haze=mix(vec3(.085,.133,.32),vec3(.42,.63,.84),light);
		haze+=vec3(.32,.27,.22)*smoothstep(.41,.85,n+.16*light);
		haze+=vec3(.14,.31,.27)*(1.-smoothstep(-.4,1.18,clear_dist));
		float a=1.-exp(-density*length_y*visibility/(dy*float(steps)));
		color+=trans*haze*a;
		trans*=1.-a;
		at+=stride;
	}
	ALBEDO=color/max(1.-trans,.001);
	ALPHA=1.-trans;
}
