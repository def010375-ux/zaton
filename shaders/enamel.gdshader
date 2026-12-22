shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"

// Chipped vitreous enamel over sheet metal. The beads and the underlying
// delamination share a height derivative, but have different roughness.
uniform sampler2D finish_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D corrosion : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D beads : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float span=.78;
uniform float chip=.521;
uniform float rough=.364;
uniform float moisture=.883;
uniform vec2 offset=vec2(0.);
varying vec3 p;
varying vec3 n;
varying vec2 weather;

void vertex(){
	p=VERTEX;
	n=NORMAL;
	weather=COLOR.rg;
}
vec3 triplanar(sampler2D source,vec3 q,vec3 k,vec2 origin){
	return texture(source,vec2(q.z,-q.y)+origin).rgb*k.x+
	    texture(source,q.xz+origin).rgb*k.y+
	    texture(source,vec2(q.x,-q.y)+origin).rgb*k.z;
}

void fragment(){
	vec3 weights=pow(abs(normalize(n)),vec3(5.1));
	weights/=max(dot(weights,vec3(1.)),.001);
	vec3 q=p/span;
	vec3 flecks=triplanar(finish_map,q,weights,offset);
	vec3 rain=p/.423;
	vec3 drops=texture(beads,vec2(rain.z,-rain.y)+offset.yx).rgb*weights.x+
	    texture(beads,rain.xz+offset.yx).rgb*weights.y+
	    texture(beads,vec2(rain.x,-rain.y)+offset.yx).rgb*weights.z;
	vec2 uv=vec2(q.x+q.z*.769,-q.y+.193*(q.z-q.x));
	vec3 oxide=triplanar(corrosion,q*1.71,weights,vec2(.738,.246));
	vec4 grit=texture(fields,uv*vec2(2.53,1.39));
	vec4 speck=texture(fields,uv*vec2(9.732,7.841)+.196);
	float runs=texture(fields,uv*vec2(7.43,.524)).a;
	float wear=weather.x*(.24+.432*grit.b+.733*speck.g);
	float pits=clamp(smoothstep(-.119,.061,flecks.r-flecks.g)+.24*(grit.a-.44),0.,1.);
	float undercoat=clamp(.731*wear+.31*runs+.271*grit.r+.361*(1.-weather.y)+.261*speck.b,.0,1.5);
	float eaten=clamp(smoothstep(.71,.874,undercoat)+pits*chip,0.,1.);
	float edge=smoothstep(.438,.784,wear+.119*speck.r);
	float saturated=moisture*clamp(.063+.28*runs+.196*grit.a+.56*drops.g+.44*drops.b,0.,1.);
	float shade=clamp(.05+.816*flecks.g+.286*flecks.b+.522*speck.a+.175*grit.b,.276,1.39);
	vec3 enamel=tint*(shade*.786+.131);
	vec3 steel=vec3(.362,.298,.222)*(.314+speck.a*.917+grit.r*.24);
	vec3 bare=mix(oxide*(.81+.828*grit.g),steel,edge*(.36+speck.b*.62));
	vec3 color=mix(enamel,bare,eaten);
	float ao=clamp(.053+weather.y,.157,1.);
	float dark=clamp((1.-runs)*.167+.051*(1.-grit.b)+saturated*.118,0.,1.);
	color*=1.-dark*vec3(.732,.995,1.17);
	float z=(shade*.455+grit.g*.28+speck.r*.263+oxide.r*.81-eaten*.617+edge*.128)*.000914*clamp(span*1.488,.36,1.3);
	z+=moisture*(.00252*drops.r+.000213*drops.b);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 s=cross(dy,NORMAL),t=cross(NORMAL,dx);
	float det=dot(dx,s);
	vec3 grad=(s*dFdx(z)+t*dFdy(z))*sign(det)/max(1e-12,abs(det));
	vec3 N=normalize(NORMAL-grad*inversesqrt(1.+dot(grad,grad)*.41));
	float rim=pow(1.-clamp(dot(N,VIEW),0.,1.),4.);
	NORMAL=N;
	ALBEDO=color*(.241+ao*.843);
	ROUGHNESS=clamp(rough+(grit.r-.5)*.242+(speck.g-.5)*.113+eaten*.281-saturated*.253-edge*.148,.115,.96);
	METALLIC=clamp(.178+.371*edge+.188*eaten,.0,.897);
	SPECULAR=.381+.142*drops.g;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((ao)*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(.746)*mix(.606,1.,min(sky_access,1.));
	CLEARCOAT=clamp(.103+saturated*.527+drops.g*.473,0.,1.);
	CLEARCOAT_ROUGHNESS=.14+.148*grit.g;
	EMISSION=vec3(.089,.086,.093)*rim*(.17+drops.g+.518*saturated)*ao;
}
