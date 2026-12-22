shader_type spatial;
render_mode cull_disabled,unshaded,blend_mix,depth_draw_never;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform float wind=0.;
uniform float flow=1.;
uniform float mist=.5;
uniform float seed=0.;
uniform float clarity=.7;
uniform vec3 tint:source_color=vec3(.69,.85,.96);
varying vec3 world_p;

void vertex(){
	vec3 p=VERTEX;
	float fall=UV.y;
	float t=TIME*1.35+seed;
	p.x*=.46+fall*.71;
	p.x+=fall*(.056*sin(t*4.3+fall*5.)+.047*cos(t*3.-fall*13.5))+wind*(fall*fall);
	p.z+=fall*.025*cos(t*.85+fall*31.7);
	VERTEX=p;
	world_p=(MODEL_MATRIX*vec4(p,1.)).xyz;
}
void fragment(){
	float v=UV.y;
	float t=TIME*flow+seed;
	float u=UV.x+.013*sin(v*28.-t*21.)*v;
	float y=(sqrt(.14+v)-.374)*1.48;
	vec4 thread=texture(fields,vec2(u*.83+seed,(y-t*1.82)*.055));
	vec4 thread2=texture(fields,vec2(u*1.87-seed*1.12,(y-t*1.35)*.138));
	vec4 spray=texture(fields,vec2(u*.56+t*.055,(y-t*1.33)*.966));
	float column=1.-abs(u*2.-1.);
	float inside=smoothstep(.04,.3+thread.a*.45,column);
	float jets=smoothstep(.38,.66,thread.g*.5+thread2.b*.41+spray.b*.19);
	float drops=smoothstep(.5,.91,spray.b*thread2.g*1.86)*(1.-v*.73);
	float haze=mist*v*.53;
	float opacity=inside*pow(clamp(jets+drops+haze,.0,1.0),1.26);
	opacity*=1.-smoothstep(.972,1.,v);
	float sparkle=pow(spray.b,.3)*smoothstep(.62,.95,thread2.b+spray.g*.112)*3.;
	ALBEDO=tint*(.4+jets*.55+sparkle+spray.g*.27+thread.r*.23);
	ALPHA=clamp(clarity*opacity,.0,.93);
}
