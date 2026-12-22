shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never,skip_vertex_transform;
#include "res://shaders/powder.gdshaderinc"

varying vec4 strand;
varying vec2 face;
varying float soft;
void vertex(){
	vec3 p=MODELVIEW_MATRIX[3].xyz;
	float scale=INSTANCE_CUSTOM.x;
	float t=INSTANCE_CUSTOM.y;
	float a=INSTANCE_CUSTOM.z;
	float r=a+.34*t*sin(a*13.9);
	vec2 spin=vec2(cos(r),sin(r));
	face=mat2(spin,vec2(-spin.y,spin.x))*VERTEX.xy*2.;
	strand=INSTANCE_CUSTOM;
	soft=smoothstep(.058,.136,-p.z);
	VERTEX=p+vec3(VERTEX.xy,.0)*scale;
}
void fragment(){
	float age=strand.y;
	float seed=strand.z;
	vec3 noise=pressure(vec3(face*.269,age*.297)+vec3(seed*.308,seed*.761,seed*.203));
	float body=1.-smoothstep(.071,.979,length(face)+.291*(noise.b-.5));
	float dust=smoothstep(.156,.978,noise.r*.718+noise.g*.623-.02*age);
	float fold=smoothstep(.12,.512,abs(noise.r-.45)*.471+noise.g*.384);
	float cloud=body*body*dust*(.431+.67*fold);
	// The first curl catches the glow. The veil behind it turns blue-grey.
	float glow=1.-smoothstep(.004,.112,age);
	vec3 cold=mix(vec3(.172,.201,.224),vec3(.617,.69,.717),noise.r);
	ALBEDO=cold+glow*vec3(1.71,.718,.184)*mix(.1,1.,dust);
	ALPHA=soft*strand.w*cloud;
}
