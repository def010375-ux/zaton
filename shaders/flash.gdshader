shader_type spatial;
render_mode unshaded,blend_add,cull_front,depth_draw_never,fog_disabled;
#include "res://shaders/powder.gdshaderinc"

instance uniform vec4 shot=vec4(.0,.0,1.,1.);
varying vec3 origin;
varying vec3 edge;

void vertex(){
	edge=VERTEX;
	origin=(inverse(MODELVIEW_MATRIX)*vec4(.0,.0,.0,1.)).xyz;
}

void fragment(){
	vec3 ray=normalize(edge-origin);
	vec3 to_entry=(-sign(ray)*.5-origin)/(ray+vec3(.00001));
	vec3 start=origin+ray*max(max(to_entry.x,to_entry.y),to_entry.z);
	vec3 stride=(edge-start)/14.;
	float elapsed=shot.x;
	float variation=shot.y;
	float fire=shot.z;
	float width=shot.w;
	vec3 gust=vec3(variation*.287,variation*.767,variation*.317-elapsed*.711);
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	float age=elapsed*.381;
	float heat=.0;
	float tail=.0;
	float crown=.0;
	float mass=.0;
	vec3 energy=vec3(.0);
	vec3 p=start+stride*(.3+.4*grain);
	for(int i=0;i<14;i++){
		float z=.5-p.z;
		vec3 n=pressure(vec3(p.xy*1.67,z*1.12)+gust)-.5;
		vec2 q=p.xy+vec2(n.b,n.r)*(.043+.134*z);
		float y=z-.093*elapsed;
		float bell=smoothstep(.025,.43,y)*(1.-smoothstep(.457,1.,y));
		float root=(1.-smoothstep(.045,.272,y));
		float axial=max(.0,1.-smoothstep(.377,.946,y));
		float radius=length(q);
		float lobe=abs(q.x*q.y)*2./max(.00001,dot(q,q));
		float petals=lobe*lobe*lobe*root;
		float outer=.029+(.16*bell+.057*axial+.162*petals)*width;
		float d=outer-radius+n.r*.218+n.g*.127;
		float flame=clamp(.14+6.46*d,.0,1.)*smoothstep(.0,.151,axial);
		float taper=smoothstep(-.037,.04,y)*(1.-smoothstep(.63,.98,z));
		float turbulence=clamp(.691+n.r*1.72+n.g*.861,.0,1.);
		float core=exp2(-radius*radius*588.)*axial;
		float hot=clamp(core*1.4+flame*turbulence-age,.0,1.);
		float base=exp2(-radius*radius*48.)*axial;
		float amber=flame*flame*(.37+.63*turbulence);
		float boundary=1.-smoothstep(.365,.491,length(p.xy));
		float w=taper*boundary;
		heat+=hot*hot*w;
		tail+=amber*w;
		crown+=base*w;
		mass+=core*root*w;
		p+=stride;
	}
	energy=vec3(1.,.207,.016)*tail*.751+vec3(1.,.593,.167)*heat*2.694;
	energy+=vec3(.93,.31,.069)*crown*.201+vec3(.72,.597,1.21)*mass*2.319;
	ALBEDO=energy*length(stride)*8.921*fire;
	ALPHA=1.;
}
