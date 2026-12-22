shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley;
#include "res://shaders/estate.gdshaderinc"
#include "res://shaders/wind.gdshaderinc"
uniform vec3 sunlight=vec3(.29,.335,-.877);
uniform sampler2D patina:repeat_enable,filter_linear_mipmap;
uniform vec4 pressure[8];
varying float shade;
varying vec3 wp;
varying flat vec2 paint;

const vec3 pigments[8]=vec3[](
    vec3(.127,.047,.022),vec3(.379,.206,.067),
    vec3(.167,.172,.037),vec3(.693,.387,.059),
    vec3(.337,.091,.037),vec3(.456,.283,.121),
    vec3(.764,.027,.006),vec3(.034,.009,.006)
);
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	wp=VERTEX;
	vec3 trait=COLOR.rgb;
	trait.b=fract(trait.b+dot(p.xz,vec2(.762,.138)));
	float d=length(CAMERA_POSITION_WORLD-p);
	vec3 wind=flexion(wp,trait,UV2.x*.32);
	float flex=clamp(4.62*trait.r,.0,1.);
	if(d<18.){
		for(int j=0;j<8;j++){
			vec3 delta=wp-pressure[j].xyz;
			float fold=max(0.,1.-dot(delta.xz,delta.xz)*2.1-.263*delta.y*delta.y);
			float amount=fold*fold*pressure[j].w*flex;
			wind+=vec3(delta.x,-.093,delta.z)*amount*1.458;
		}
	}
	// The person pushes aside flexible shoots while the roots stay fixed.
	vec3 near_eye=wp+wind-CAMERA_POSITION_WORLD;
	float close=1.-smoothstep(.241,1.093,length(near_eye.xz));
	float duck=smoothstep(-1.322,-.392,near_eye.y)*close;
	float bend=duck*clamp((wp.y-p.y)*1.48,.0,1.);
	wind+=bend*vec3(near_eye.x*.711,-1.071,near_eye.z*.711);
	float shrink=1.-smoothstep(24.,41.,d+3.1*trait.b);
	VERTEX=p+(wp-p+wind)*shrink;
	paint=vec2(floor(UV2.y*8.),fract(UV2.y*8.));
	shade=COLOR.g*mix(.567,1.,smoothstep(.0,.48,wp.y-p.y));
}
void fragment(){
	if(dot(VERTEX,VERTEX)<.0225)discard;
	int k=clamp(int(paint.x+.37),0,7);
	vec3 natural=pigments[k];
	vec4 scar=texture(patina,wp.xz*1.49+wp.y*.632);
	float blade=1.-smoothstep(.03,.176,abs(UV.x-.5));
	float touch=mix(.641,1.103,smoothstep(.193,.757,scar.b+.37*paint.y));
	float vein=.77+scar.g*.416+.14*blade;
	float season=.651+paint.y*.507;
	vec3 colour=natural*vein*season*touch;
	float transmission=max(.0,dot(normalize(wp-CAMERA_POSITION_WORLD),sunlight));
	float halo=.039+.526*pow(transmission,3.);
	bool fruit=k==6;
	ALBEDO=colour*shade;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((shade)*mix(1.,sky_access,.73),.0,1.);
	AO_LIGHT_AFFECT=(.613)*mix(.606,1.,min(sky_access,1.));
	EMISSION=colour*(halo+.068*float(fruit))*shade;
	BACKLIGHT=colour*.32;
	ROUGHNESS=fruit?.338:.741;
	SPECULAR=fruit?.481:.163;
}
