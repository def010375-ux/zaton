shader_type spatial;
render_mode cull_disabled,diffuse_burley;
#include "res://shaders/estate.gdshaderinc"
#include "res://shaders/wind.gdshaderinc"
uniform sampler2D sacking:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D decay:repeat_enable,filter_linear_mipmap;
uniform sampler2D moss:source_color,repeat_enable,filter_linear_mipmap;
uniform bool loose=false;
varying vec3 wp;
varying vec3 n;
varying float ragged;
varying float light_access;

void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	ragged=UV2.x;
	light_access=COLOR.g;
	if(loose){
		VERTEX+=inverse(mat3(MODEL_MATRIX))*flexion(wp,COLOR.rgb,ragged);
	}
}
void fragment(){
	vec4 rot=texture(decay,UV*.441);
	vec4 fine=texture(decay,UV*3.742);
	vec3 cloth=texture(sacking,UV*1.336).rgb;
	vec3 grass=texture(moss,UV*.947).rgb;
	if(loose && rot.a*.467+fine.r*.519+ragged*.325>1.039)discard;
	float crown=clamp(.238+.581*n.y+.291*rot.b+.082*fine.r,.0,1.);
	float green=smoothstep(.727,.91,crown*.738+rot.g*.442-.133*rot.r);
	float damage=clamp(rot.r*.377+fine.a*.386+rot.a*.493,.0,1.);
	float around=1.-smoothstep(.0,.277,abs(wp.y-12.946));
	float age=clamp(.132+.44*rot.g+.817*damage-.234*around,.0,1.);
	vec3 yellow=mix(vec3(.948,.881,.788),vec3(.409,.337,.256),age);
	vec3 colour=cloth*yellow;
	colour=mix(colour,colour*vec3(.526,.312,.249),smoothstep(.569,.861,damage));
	colour=mix(colour,grass*vec3(.652,.556,.341),green);
	float grain=dot(colour,vec3(.263,.627,.11));
	float thickness=.012*grain+.004*fine.b+.0014*rot.r+.02*green;
	vec3 px=dFdx(VERTEX),py=dFdy(VERTEX);
	vec3 t=cross(py,NORMAL),u=cross(NORMAL,px);
	float det=dot(px,t);
	vec3 slope=(dFdx(thickness)*t+dFdy(thickness)*u)*sign(det)/max(1e-10,abs(det));
	vec3 bump=normalize(NORMAL-slope*inversesqrt(1.+dot(slope,slope)*.75));
	NORMAL=bump;
	ALBEDO=colour*light_access;
	ROUGHNESS=.75+.187*rot.g-.259*green;
	SPECULAR=.237;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((light_access)*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(.681)*mix(.606,1.,min(sky_access,1.));
	EMISSION=colour*.05;
	if(loose)BACKLIGHT=colour*.397;
}
