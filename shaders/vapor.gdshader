shader_type spatial;
render_mode cull_disabled,unshaded,blend_mix,depth_draw_never;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec3 color:source_color=vec3(.49,.67,.68);
uniform float gain=1.;
uniform float opacity=.36;
uniform float seed=0.;
uniform float speed=.063;
uniform vec2 flow=vec2(1.,-.2);
uniform float softness=.53;
uniform float min_distance=.34;
uniform float falloff=4.;
uniform bool billboard=true;
uniform bool vertical=false;
void vertex(){
	if(billboard){
		mat4 b=INV_VIEW_MATRIX;
		if(vertical) {
			b[1]=vec4(0.,1.,0.,0.);
			b[0]=vec4(normalize(cross(b[1].xyz,b[2].xyz)),0.);
			b[2]=vec4(normalize(cross(b[0].xyz,b[1].xyz)),0.);
		}
		b[0]*=length(MODEL_MATRIX[0].xyz);
		b[1]*=length(MODEL_MATRIX[1].xyz);
		b[2]*=length(MODEL_MATRIX[2].xyz);
		b[3]=MODEL_MATRIX[3];
		MODELVIEW_MATRIX=VIEW_MATRIX*b;
	}
}
void fragment(){
	float t=TIME*speed+seed;
	vec2 radial=2.*(UV-.5);
	vec4 gr=texture(fields,(UV-t*flow)*vec2(.34,.26));
	vec4 grit=texture(fields,(UV.yx+t*flow.yx*.72)*vec2(.22,.31)+vec2(.6,.21));
	float fog=clamp(gr.r*.81+grit.a*.68+.17*gr.g+grit.b*.094-.38,0.,1.);
	float shape=pow(max(0.,1.-dot(radial,radial)),falloff);
	float raw_depth=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw_depth,1.);
	float difference=VERTEX.z-back.z/back.w;
	float soft=smoothstep(.0,softness,difference)*smoothstep(.04,min_distance,-VERTEX.z);
	ALBEDO=color*gain*(.81+grit.a*.26);
	ALPHA=opacity*shape*fog*soft;
}
