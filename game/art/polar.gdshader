shader_type sky;
uniform vec3 zenith : source_color = vec3(0.026,0.088,0.209);
uniform vec3 horizon : source_color = vec3(0.48,0.81,0.97);
float hash21(vec2 p){
	return fract(sin(dot(p,vec2(41.7,233.3)))*4575.2312);
}
void sky(){
	vec3 d=EYEDIR;
	float h=max(.0,d.y);
	vec2 uv=d.xy;
	float t=TIME*.044;
	vec3 col=mix(horizon,zenith,1.0-exp(-h*5.1));
	float aurora=sin(d.x*7.+t)*.11+.38+sin(d.x*14.-t)*.06;
	float glow=exp(-abs(h-aurora)*12.)*(.65+.25*sin(74.*d.x+t)+.1*cos(151.*d.x-t));
	col+=glow*vec3(.06,.69,.57)*smoothstep(.06,.37,h);
	vec2 st=uv*460.;
	float star=step(.995,hash21(floor(st)))*max(.0,1.-length(fract(st)-.5)*2.3);
	col+=star*smoothstep(.13,.32,h);
	float a=distance(d,normalize(vec3(.35,.22,-1.)));
	col+=vec3(1.,.74,.44)*(.6*exp(-a*8.)+.18*exp(-a*3.)+smoothstep(.036,.032,a));
	COLOR=col;
}
