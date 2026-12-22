shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"

uniform sampler2D patina : repeat_enable,filter_linear_mipmap;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform sampler2D paper : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D cloth : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool textile=false;
uniform bool room_lit=false;
uniform float wind_clock=.0;
uniform float illumination=1.;
varying vec3 model_pos;
varying vec3 traits;
varying vec2 coords;
varying float seed;

void vertex(){
	vec3 w=MODEL_MATRIX[3].xyz;
	seed=fract(dot(w,vec3(.14387,1.76382,.273)));
	traits=COLOR.rgb;
	model_pos=VERTEX;
	coords=vec2(VERTEX.x+VERTEX.z,-VERTEX.y);
	if (textile) {
		float hang=traits.r;
		float x=traits.b;
		float t=wind_clock+seed*19.163;
		float air=.41+.28*sin(.953*t)+.196*sin(t*1.378+hang*2.091);
		float loop=sin(t*3.481+x*7.283+hang*4.137);
		float fold=sin(t*4.237+x*11.168-2.711*hang);
		float loose=hang*hang*air;
		VERTEX.z+=loose*(.173*loop+.061*fold+.081);
		VERTEX.x+=loose*(.072+.062*loop);
		VERTEX.y+=loose*.041*fold;
		coords.x=traits.b;
	}
}

void fragment(){
	vec2 v=coords+vec2(.73,.41)*seed;
	vec4 gr=texture(patina,v*.614);
	vec4 dust=texture(fields,v*1.279);
	float taper=clamp(traits.g,.14,1.);
	vec3 col=vec3(.0);
	if (textile) {
		vec3 weave=texture(cloth,v*.937).rgb;
		float holes=gr.r*.64+dust.g*.217+gr.g*.32;
		if(holes>.765 || (traits.r>.863 && holes>.524)){discard;}
		float tassels=smoothstep(.991,1.,sin(coords.x*37.232)+.08*gr.a);
		vec3 base=mix(vec3(.513,.382,.246),vec3(.687,.62,.532),seed);
		col=base*(.427+weave.r*3.78+gr.b*.246);
		col=mix(col,vec3(.12,.078,.052),tassels*.501);
		col*=.593+.417*taper;
		taper*=.8;
		EMISSION=col*(.028+.048*seed);
	} else {
		vec3 wallpaper=texture(paper,v*.563).rgb;
		vec3 paint=mix(vec3(.277,.16,.098),vec3(.183,.273,.207),seed);
		vec2 repeat=v*vec2(4.63,3.713);
		float bounce=.5+.5*sin(repeat.x*6.283+sin(repeat.y*6.283)*.73);
		float leaf=sin(repeat.y*12.566+repeat.x*6.283)*.167+.8;
		col=paint*(.43+.648*bounce)*leaf*wallpaper*1.32;
		vec3 top=vec3(.314,.29,.237)*wallpaper;
		col=mix(col,top,smoothstep(2.755,2.795,model_pos.y));
		col=mix(col,vec3(.056,.038,.027),1.-smoothstep(.059,.121,model_pos.y));
		col*=1.-gr.r*.698;
		float depth=1.-smoothstep(-2.87,.0,model_pos.z);
		float edge=smoothstep(1.09,1.552,abs(model_pos.x));
		taper*=.729-.321*depth-.081*edge;
		col*=mix(1.,.347,depth);
		if (room_lit) {
			float d=length((model_pos-vec3(.31,2.079,-1.747))*vec3(1.,.576,1.));
			EMISSION=col*vec3(2.34,1.013,.218)/(.167+d*d);
		}
	}
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((taper)*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(1.)*mix(.606,1.,min(sky_access,1.));
	ALBEDO=col*taper*illumination;
	ROUGHNESS=.846;
	SPECULAR=.179;
}
