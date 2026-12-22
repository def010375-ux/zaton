shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D face : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D back : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float lamplight=.17;
void fragment(){
	vec4 print_face=texture(face,UV);
	vec4 print_back=texture(back,UV);
	vec4 paper=FRONT_FACING?print_face:print_back;
	if(paper.a<.42){discard;}
	vec4 field=texture(grain,UV*4.86);
	vec4 fibers=texture(grain,UV*vec2(11.34,8.31));
	vec3 pigment=paper.rgb*(.833+.15*field.r+.146*fibers.g);
	vec3 normal=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	pigment*=1.-.061*(1.-(FRONT_FACING?print_back.g:print_face.g));
	NORMAL=normalize(normal+.034*(fibers.rgb-.5));
	ALBEDO=pigment*.812;
	EMISSION=lamplight*pigment;
	ROUGHNESS=.851+.081*fibers.r;
	SPECULAR=.288;
}