shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never,skip_vertex_transform;
#include "res://shaders/powder.gdshaderinc"
varying vec4 parcel;
varying vec2 face;
varying float soft;
varying vec3 stain;
void vertex(){
	vec3 p=MODELVIEW_MATRIX[3].xyz;
	parcel=INSTANCE_CUSTOM;
	float r=parcel.z+.81*parcel.y*cos(parcel.z*4.9);
	vec2 d=vec2(cos(r),sin(r));
	face=mat2(d,vec2(-d.y,d.x))*VERTEX.xy*2.;
	soft=smoothstep(.106,.416,-p.z);
	VERTEX=p+vec3(VERTEX.xy,.0)*parcel.x;
	NORMAL=vec3(.0,.0,1.);
	stain=COLOR.rgb;
}
void fragment(){
	vec3 q=vec3(face*.249,parcel.y*.239)+parcel.z*vec3(.414,.746,.346);
	vec3 grain=pressure(q);
	float d=length(face)+.39*(grain.b-.5);
	float cloud=1.-smoothstep(.081,.973,d);
	float g=smoothstep(.175,.878,grain.r*.68+.654*grain.g);
	float powder=cloud*g*(.384+.72*grain.b);
	ALBEDO=stain*(.64+.47*grain.r+.24*grain.g);
	ROUGHNESS=.94;
	SPECULAR=.031;
	EMISSION=stain*(.061+.14*(1.-smoothstep(.0,.17,parcel.y)));
	ALPHA=parcel.w*soft*powder;
}
