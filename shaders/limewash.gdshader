shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"

uniform sampler2D coating:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D plaster:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform sampler2D damage:repeat_enable,filter_linear_mipmap;
uniform sampler2D moss:source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 tint:source_color=vec3(.864,.903,.921);
uniform vec3 foundation:source_color=vec3(.842,.797,.759);
uniform float base_y=7.72;
uniform float span=2.74;
uniform float age=.769;
uniform bool slope=false;
uniform vec2 drift=vec2(.0);
varying vec3 wp;
varying vec3 wn;

void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float luma(vec3 x){return dot(x,vec3(.26,.63,.11));}
void fragment(){
	vec3 n=normalize(wn);
	vec2 m=vec2(abs(n.z)>.595?wp.x:wp.z,-wp.y)+drift;
	if(abs(n.y)>.71)m=wp.xz+drift;
	float level=base_y+(slope?.5*clamp(wp.x-24.,.0,14.):.0);
	float height_above=wp.y-level;
	vec4 gr=texture(fields,.173*m+vec2(.154,.6));
	vec4 grit=texture(fields,1.763*m);
	vec4 d=texture(damage,.274*m);
	vec4 cracks=texture(damage,.154*m.yx);
	vec4 tracks=texture(fields,m*vec2(.687,.064));
	vec3 render=texture(plaster,m*.628).rgb;
	vec3 scale=texture(coating,m/span+.053*(gr.ga-.5)).rgb;
	vec3 mossy=texture(moss,m*.759).rgb;
	float luminosity=luma(scale);
	float foot=1.-smoothstep(-.23,1.346+gr.a*.431,height_above);
	float pattern=gr.a*.63+.173*cracks.b+.61*d.g+.16*tracks.g;
	float cut=1.-smoothstep(.543,.893,pattern);
	float bare=smoothstep(.71,.902,age*pattern+foot*.429+(.426-luminosity)*.339);
	float split=clamp(.721*d.r+.93*cracks.r,.0,1.);
	float fracture=smoothstep(.09,.634,split)*(.51+.471*gr.g);
	float trickle=smoothstep(.458,.79,tracks.r*.623+.414*d.b+.131*gr.r);
	float wet=smoothstep(.428,.839,.64*foot+.543*trickle+.421*tracks.a);
	float growth=smoothstep(.653,.831,.599*foot+.31*d.g+.206*trickle+.316*gr.a);
	float sand=1.-smoothstep(.169,.294,luminosity);
	float falloff=bare+.136*cut;
	vec3 texture_color=scale*tint;
	texture_color=mix(texture_color,render*foundation*(.613+.437*grit.b),clamp(falloff,.0,1.));
	texture_color*=1.-.629*fracture;
	texture_color*=1.-vec3(.362,.425,.541)*trickle;
	texture_color*=.867+.182*gr.r+.097*grit.a-wet*.253;
	texture_color=mix(texture_color,mossy*vec3(.677,.816,.626),growth);
	float thick=.0049*luminosity+.0012*grit.b-.0037*sand;
	thick=mix(thick,-.012+.014*luma(render),bare);
	thick+=.00131*trickle-.00283*fracture+.00575*growth;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 bump=(u*dFdx(thick)+v*dFdy(thick))*sign(det)/max(1e-12,abs(det));
	NORMAL=normalize(NORMAL-bump*inversesqrt(1.+dot(bump,bump)*.71));
	float ao=clamp(.972-.226*foot-.246*fracture-.192*bare,.21,.97);
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((ao)*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(.74)*mix(.606,1.,min(sky_access,1.));
	ALBEDO=texture_color*ao;
	ROUGHNESS=clamp(.683+.234*grit.a-.319*wet,.286,.944);
	SPECULAR=.246+.164*wet;
	EMISSION=texture_color*.029;
}
