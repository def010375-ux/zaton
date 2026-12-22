shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D ink : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform vec4 rect=vec4(0.,0.,1.,1.);
uniform float patina=.43;
uniform float emission=.026;
uniform float sheen=.49;
uniform float seed=0.;
uniform vec3 tint : source_color=vec3(1.);
uniform float tears=.0;
uniform float alpha_cut=.45;
void fragment(){
	vec2 uv=rect.xy+UV*rect.zw;
	vec4 label=texture(ink,uv);
	vec2 edge=min(UV,vec2(1.)-UV);
	vec2 sample_point=UV*rect.zw*2.347+vec2(seed,.274-seed);
	vec4 g=texture(fields,sample_point);
	vec4 f=texture(fields,sample_point*4.519);
	float wear=1.-smoothstep(.0,.08,min(edge.x,edge.y));
	float blemish=smoothstep(.71,.902,f.a*.935+g.r*.26+wear*.17);
	if(label.a<alpha_cut||tears*(wear*.51+f.b*.613+g.g*.461)>.97){discard;}
	float dim=clamp(1.131-patina*(.381*g.b+.347*f.b+.241*wear),.36,1.12);
	vec3 col=mix(label.rgb*tint,vec3(.132,.065,.028),patina*blemish)*dim;
	ALBEDO=col;
	ROUGHNESS=clamp(sheen+patina*(.245*f.r+.29*g.r-.235),.164,.95);
	METALLIC=.033;
	SPECULAR=.363;
	EMISSION=col*emission;
}
