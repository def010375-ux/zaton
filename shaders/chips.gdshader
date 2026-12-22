shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx;
varying float steel;
void vertex(){
	steel=INSTANCE_CUSTOM.x;
}
void fragment(){
	NORMAL=FRONT_FACING?NORMAL:-NORMAL;
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.886-.561*steel;
	METALLIC=steel*.81;
	EMISSION=COLOR.rgb*.069;
}
