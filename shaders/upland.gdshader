shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D soil : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 uv=vec2(p.x+.137*p.z,-p.z-.8*p.y);
	vec3 clod=texture(soil,uv*.095).rgb;
	vec4 gr=texture(fields,uv*.013);
	vec4 small=texture(fields,uv*.116);
	float slope=1.-clamp(normalize(n).y,.0,1.);
	float green=smoothstep(.331,.838,gr.g*.786+small.r*.389);
	float wet=1.-smoothstep(7.23,9.184,p.y-.413*small.r);
	vec3 clay=mix(vec3(.497,.246,.181),vec3(.118,.136,.047),green);
	vec3 brown=mix(clod*clay,clod*.413,slope);
	ALBEDO=brown*(1.-.534*wet);
	ROUGHNESS=.911-.276*wet;
	AO=.644+.23*gr.b;
	EMISSION=brown*.137;
}
