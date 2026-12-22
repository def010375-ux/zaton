shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"
#include "res://shaders/wind.gdshaderinc"
uniform sampler2D skin:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D moss_map:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform float span=1.;
uniform float nutrition=1.;
uniform vec3 tint:source_color=vec3(.864,.794,.731);
uniform float ground=7.72;
varying vec3 wp;
varying float shade;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX+=inverse(mat3(MODEL_MATRIX))*flexion(wp,COLOR.rgb,.0);
	shade=COLOR.g;
}
float luma(vec3 x){return dot(x,vec3(.26,.64,.1));}
void fragment(){
	vec2 uv=UV/span;
	vec4 gr=texture(fields,vec2(wp.x+wp.z,-wp.y)*.531);
	vec3 veins=texture(skin,uv).rgb;
	vec3 growth=texture(moss_map,uv*.812).rgb;
	float base=1.-smoothstep(.0,.84+gr.g,wp.y-ground);
	float lichen=nutrition*smoothstep(.377,.724,.421*base+.57*gr.a+.243*gr.b);
	float age=clamp(.827+.193*gr.b+.184*gr.r,.66,1.36);
	vec3 col=mix(veins*tint*age,growth*vec3(.468,.681,.412),lichen);
	float height=.0196*luma(veins)+.013*lichen*luma(growth);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 bump=(u*dFdx(height)+v*dFdy(height))*sign(det)/max(1e-12,abs(det));
	NORMAL=normalize(NORMAL-bump*inversesqrt(1.+dot(bump,bump)*.672));
	ALBEDO=col*shade;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((shade)*mix(1.,sky_access,.73),.0,1.);
	AO_LIGHT_AFFECT=(.76)*mix(.606,1.,min(sky_access,1.));
	ROUGHNESS=.873-.26*base-.04*gr.b;
	SPECULAR=.246;
	EMISSION=col*.02;
}
