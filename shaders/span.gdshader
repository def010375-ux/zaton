shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D scale_map:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D finish_map:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform vec3 paint:source_color=vec3(.462,.22,.11);
uniform float age=.63;
uniform float metal=.424;
uniform float rough=.648;
varying vec3 world_p;
varying vec3 normal_world;
varying vec2 use;
void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	use=COLOR.rg;
}
void fragment(){
	vec2 uv=vec2(world_p.x-world_p.z*.684,-world_p.y+.263*world_p.z+world_p.x*.171)*.473;
	vec4 gr=texture(fields,uv*.231);
	vec3 rust=texture(scale_map,uv).rgb;
	vec3 enamel=texture(finish_map,uv*1.471).rgb;
	float cloud=gr.b*.326+gr.g*.391+gr.a*.493;
	float pitted=smoothstep(.183,.87,cloud+.236*use.x+.286*(1.-use.y));
	float stress=1.-abs(normal_world.y);
	float corrosion=clamp(.99*pitted*age+.196*use.x+.069*stress,.0,.98);
	float light=dot(enamel,vec3(.281,.506,.213));
	vec3 pigment=paint*(.48+1.79*light+gr.r*.276);
	vec3 oxide=rust*vec3(1.293,1.119,1.087);
	vec3 base=mix(pigment,oxide,corrosion);
	float low=smoothstep(18.64,21.114,world_p.y);
	float shade=use.y*(.43+.58*low)*(.759+.246*gr.a);
	base*=shade;
	ALBEDO=base;
	ROUGHNESS=mix(rough,.821,corrosion);
	METALLIC=mix(metal,.174,corrosion);
	SPECULAR=.489;
	AO=use.y;
	AO_LIGHT_AFFECT=.613;
	EMISSION=base*vec3(.308,.186,.106)*(.622+.397*normal_world.y);
}
