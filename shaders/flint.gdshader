shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never;
varying float alpha_g;
varying float tint;
void vertex(){
	alpha_g=INSTANCE_CUSTOM.x;
	tint=INSTANCE_CUSTOM.y;
}
void fragment(){
	float edge=1.-smoothstep(.0,.08,min(min(UV.x,UV.y),1.-UV.x-UV.y));
	float angle=abs(dot(NORMAL,VIEW));
	float rim=pow(1.-angle,3.);
	float gleam=pow(clamp(dot(normalize(NORMAL+VIEW),normalize(vec3(.5,.91,.2))),.0,1.),24.);
	ALBEDO=mix(vec3(.081,.194,.248),vec3(.57,.74,.84),tint*.537);
	METALLIC=.454;
	ROUGHNESS=.12;
	EMISSION=vec3(.592,.829,.915)*(.175+.544*edge+rim*.666+gleam*2.731);
	ALPHA=alpha_g*clamp(.341+.37*edge+.37*rim+.71*gleam,.19,.91);
}
