shader_type spatial;
render_mode unshaded, cull_disabled,blend_add,depth_draw_never,skip_vertex_transform;

// An individual particle is a short trail aligned to its projected velocity.
// The emitter is instanced, so all splashes and sparks use two draw calls.
uniform vec3 tint:source_color;
uniform float height=.041;
uniform float width=.02;
uniform float stretch=.014;
uniform float gain=1.;
uniform bool hot_flake=false;
varying float strength;
varying float gradient;
void vertex(){
	vec3 vel=(mat3(VIEW_MATRIX)*INSTANCE_CUSTOM.xyz);
	vec3 dir=vec3(normalize(vel.xy+vec2(.0001)),0.);
	vec3 side=vec3(dir.y,-dir.x,0.);
	vec3 pos=MODELVIEW_MATRIX[3].xyz;
	float scale=1.+.42*fract(abs(INSTANCE_CUSTOM.z*9.234));
	float length3=min(.251,height+length(vel.xy)*stretch);
	if(hot_flake)length3*=.54+.81*fract(abs(vel.z*12.361));
	vec3 delta=dir*VERTEX.y*length3*scale+side*VERTEX.x*width*scale;
	VERTEX=pos+delta;
	strength=INSTANCE_CUSTOM.w;
	gradient=fract(abs(INSTANCE_CUSTOM.z*36.124));
}
void fragment(){
	vec2 v=UV*2.-1.;
	float glint=1.-smoothstep(.0,1.,dot(v,v));
	float tail=smoothstep(-1.,.52,-v.y);
	ALBEDO=tint*gain*(.721+.482*gradient);
	ALPHA=strength*glint*(.337+tail*.672);
	if(hot_flake){
		float glow=smoothstep(-.567,.821,-v.y);
		ALBEDO=mix(tint,vec3(1.,.817,.415),glow*glow)*gain;
		ALPHA=glint*strength*mix(.131,1.,glow)*(.358+.791*gradient);
	}
}
