shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"
uniform sampler2D cement:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D moss_map:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform sampler2D grime:repeat_enable,filter_linear_mipmap;
varying vec3 wp;
varying vec3 norm;
varying vec2 relief;
varying float height;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	height=VERTEX.y;
	relief=COLOR.rg;
}
void fragment(){
	vec2 uv=abs(norm.y)>.71?wp.xz:vec2(wp.x+wp.z,-wp.y);
	vec3 aggregate=texture(cement,uv*.648).rgb;
	vec3 green=texture(moss_map,uv*.876).rgb;
	vec4 flooring=texture(fields,wp.xz*.78);
	vec4 wear=texture(grime,uv*.63);
	vec4 drip=texture(grime,uv*vec2(1.063,.348));
	vec4 fine=texture(fields,uv*2.7);
	float water=smoothstep(.492,.742,drip.g*.474+drip.a*.677);
	float stain=smoothstep(.549,.792,wear.r*.59+wear.a*.46+relief.x*.174);
	float low=1.-smoothstep(.0,.944,height-.46*flooring.a);
	float moss=smoothstep(.479,.857,low+.61*wear.b-.624*norm.y);
	float bar=abs(height-1.071+.029*(wear.a-.48));
	float caution=smoothstep(.318,.373,bar)*(1.-smoothstep(.536,.577,bar));
	float clean=smoothstep(.131,.417,bar)*(1.-smoothstep(.694,.916,bar));
	float bleach=clamp(1.239-.486*drip.g-.467*wear.b-.631*relief.x+.31*fine.r,.0,1.);
	vec3 old=aggregate*vec3(.961,.856,.754);
	vec3 stripe=mix(vec3(.717,.635,.502),vec3(.536,.107,.056),caution);
	vec3 colour=mix(old,stripe,clean*bleach);
	colour*=mix(vec3(1.05),vec3(.441,.338,.311),water*.439+stain*.561);
	colour=mix(colour,green*vec3(.41,.47,.262),moss);
	float grain=dot(colour,vec3(.26,.64,.1));
	float bump=.021*grain+.0031*fine.a+.005*drip.g+.012*moss;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 t=cross(dy,NORMAL),u=cross(NORMAL,dx);
	float det=dot(dx,t);
	vec3 incline=(dFdx(bump)*t+dFdy(bump)*u)*sign(det)/max(1e-10,abs(det));
	NORMAL=normalize(NORMAL-incline*inversesqrt(1.+dot(incline,incline)*.52));
	ALBEDO=colour*relief.y;
	ROUGHNESS=.812-.251*low-.157*water;
	SPECULAR=.287;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((relief.y)*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(.728)*mix(.606,1.,min(sky_access,1.));
	EMISSION=colour*.038;
}
