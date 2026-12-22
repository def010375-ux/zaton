shader_type spatial;
render_mode cull_disabled,unshaded;
uniform sampler2D needles : repeat_disable,filter_linear_mipmap;
varying vec4 type_tint;
varying vec2 tile;
void vertex(){
	float i=floor(INSTANCE_CUSTOM.r*7.+.5);
	tile=vec2(mod(i,4.),floor(i*.25));
	type_tint=INSTANCE_CUSTOM;
}
void fragment(){
	vec2 uv=(tile+clamp(UV,vec2(.004),vec2(.996)))*vec2(.25,.5);
	vec4 record=texture(needles,uv);
	ALPHA=record.a;
	ALPHA_SCISSOR_THRESHOLD=.36;
	float seed=type_tint.g;
	float windward=1.-UV.x;
	float height=1.-UV.y;
	float autumn=smoothstep(.493,.853,seed*.67+record.g*.533);
	vec3 shade=mix(vec3(.029,.032,.018),vec3(.107,.037,.018),autumn);
	vec3 edge=mix(vec3(.209,.112,.037),vec3(.574,.193,.038),autumn);
	float scatter=clamp(height*.587+windward*.173+record.r*.574-.257,.0,1.);
	vec3 canopy=mix(shade,edge,scatter*scatter);
	vec3 timber=vec3(.053,.038,.033)*(.54+record.r*.79);
	vec3 tint=mix(canopy,timber,smoothstep(.44,.67,record.b));
	ALBEDO=tint*(.716+.349*seed)*(.718+.281*type_tint.b+.293*height);
}
