shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.005837))));}
void fragment(){
	vec3 c=COLOR.rgb;
	if(!OUTPUT_IS_SRGB){c=pow(c,vec3(2.2));}
	float stone=hash(floor(pos.xz*38.+pos.y*9.));
	ALBEDO=c*(.92+stone*.065);
	ROUGHNESS=.87;
	if(c.r>.98 && c.g>.74 && c.b<.55){
		EMISSION=vec3(1.2,.69,.19)*(.93+.07*sin(TIME*2.+pos.x*12.));
	}else if(c.g>.83 && c.b>.96 && c.r<.42){
		EMISSION=vec3(.13,.8,1.);
	}else if(c.b>.84 && c.r>.55){
		ALBEDO*=vec3(.90,.92,.96)*(.97+.025*sin(pos.z*2.+sin(pos.x*4.)));
		EMISSION=vec3(.012,.025,.044);
	}else if(c.r>.89 && c.g>.57 && c.b<.46){
		EMISSION=vec3(.32,.16,.04);
	}
}
