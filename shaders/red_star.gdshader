shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled;

uniform float luminosity=1.;
uniform float run;
uniform vec3 travel;
uniform float spread=1.;
uniform bool jet=false;
varying float core_size;
varying float phase;
void vertex(){
	vec3 vel=(mat3(VIEW_MATRIX)*travel);
	vec3 dir=vec3(normalize(vel.xy+vec2(.0001)),0.);
	vec3 side=vec3(dir.y,-dir.x,0.);
	vec3 centre=MODELVIEW_MATRIX[3].xyz;
	float dist=length(centre);
	core_size=clamp(.17+.023*dist,.34,1.);
	if (jet){
		float length3=min(1.047,.073+length(vel.xy)*.061);
		VERTEX=centre+side*VERTEX.x*.271+dir*(VERTEX.y-.43)*length3;
	}else{
		float diameter=mix(1.171,7.927,smoothstep(.0,24.,dist))*spread;
		VERTEX=centre+VERTEX*diameter;
	}
	phase=run;
}
void fragment(){
	vec2 p=(UV-.5)*2.;
	float q=dot(p,p);
	float flicker=.917+.147*sin(97.23*phase)+.118*sin(146.1*phase)+.066*cos(231.*phase);
	vec3 color=vec3(.0);
	if(jet){
		float c=p.x+.087*sin(phase*57.224+p.y*11.331);
		float u=UV.y;
		float glow=exp(-19.*abs(c))*(1.-smoothstep(.22,1.,u));
		float edge=exp(-4.38*abs(c))*(1.-smoothstep(.19,1.,u));
		color=glow*vec3(9.4,1.34,.311)+edge*vec3(3.21,.095,.037);
	}else{
		float rad=sqrt(q);
		float ring=exp(-6.43*rad);
		float centre=exp(-31.32*rad);
		float core=exp(-48.*rad/core_size);
		float flash=pow(1.-min(rad,1.),2.)*exp(-49.*abs(p.y));
		float spine=exp(-84.*abs(p.x))*exp(-8.279*abs(p.y));
		color=vec3(1.,.008,.002)*(1.053*ring+1.62*flash+.624*spine);
		color+=vec3(21.9,.182,.071)*centre+vec3(44.,18.,9.8)*core;
	}
	ALBEDO=color*luminosity*flicker;
	ALPHA=1.-smoothstep(.72,1.1,q);
}
