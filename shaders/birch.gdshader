shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"
#include "res://shaders/wind.gdshaderinc"

uniform sampler2D skin:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D foot:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D moss_map:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform vec3 sunlight=vec3(.316,.324,-.84);
uniform float ground=7.72;
varying vec3 wp;
varying float shade;
varying float elevation;
varying float offset;
varying vec3 n;

void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	elevation=VERTEX.y;
	offset=dot(MODEL_MATRIX[3].xz,vec2(.416,.221));
	VERTEX+=inverse(mat3(MODEL_MATRIX))*flexion(wp,COLOR.rgb,.0);
	shade=COLOR.g;
}
float luma(vec3 x){return dot(x,vec3(.254,.667,.079));}
void fragment(){
	vec2 address=vec2(wp.x+wp.z,-wp.y);
	vec4 broad=texture(fields,address*.212+offset);
	vec4 dune=texture(fields,address*.689);
	vec2 uv=UV+vec2(offset*.114,offset*.832);
	vec2 rings=uv+(dune.rg-.5)*.043+(broad.rb-.5)*.084;
	vec3 first=texture(skin,rings).rgb;
	vec3 second=texture(skin,vec2(-1.78,1.27)*rings+vec2(.211,.823)).rgb;
	float cut=smoothstep(.367,.62,broad.g+.351*dune.b-.123);
	vec3 paper=mix(first,second,cut);
	vec3 deep=texture(foot,uv*1.229).rgb;
	vec3 moss=texture(moss_map,uv*.932).rgb;
	float fleck=mix(.581,1.221,.637*dune.r+.363*broad.g);
	float base=1.-smoothstep(.0,1.312,elevation);
	float dry=smoothstep(.437,.563,broad.b*.61+dune.b*.336+.481*base+.087*(1.-n.z)-.217);
	float old=smoothstep(.602,.728,.47*broad.r+.44*dune.a+.147*dune.g+.31*base);
	float sap=clamp(.191+base*.627+(dune.g-.5)*.41,.0,1.);
	float damp=1.-smoothstep(.026,.642,elevation-.164*broad.a);
	float lum=luma(paper);
	vec3 colour=paper*mix(vec3(1.13,1.12,1.071),vec3(.681,.582,.426),sap);
	colour=mix(colour,deep*vec3(.613,.592,.551),dry*.93);
	colour=mix(colour,moss*vec3(.54,.629,.456),old*.914);
	float amount=.0093*lum+.028*dry*luma(deep)+old*.013*luma(moss);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 slope=(dFdx(amount)*u+dFdy(amount)*v)*sign(det)/max(1e-10,abs(det));
	NORMAL=normalize(NORMAL-slope*inversesqrt(1.+dot(slope,slope)*.516));
	float rim=clamp(dot(n,sunlight),.0,1.);
	colour*=fleck*(1.-damp*.342)*shade;
	ALBEDO=colour;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((shade)*mix(1.,sky_access,.73),.0,1.);
	AO_LIGHT_AFFECT=(.728)*mix(.606,1.,min(sky_access,1.));
	ROUGHNESS=.721+.092*dune.r-.272*damp;
	SPECULAR=.267;
	EMISSION=colour*(.047+.066*rim);
}
