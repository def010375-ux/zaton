shader_type spatial;
render_mode cull_disabled,world_vertex_coords,diffuse_lambert;
#include "res://shaders/estate.gdshaderinc"
#include "res://shaders/meadow.gdshaderinc"

void vertex(){
	vec4 pigmentation=stalk(VERTEX,NORMAL,MODEL_MATRIX,INSTANCE_CUSTOM,UV2,UV.y,CAMERA_POSITION_WORLD,15.72);
	straw=pigmentation.rgb;
	self_shade=pigmentation.a;
	point_m=VERTEX;
}
void fragment(){
	float vein=1.-abs(UV.x*2.-1.);
	vec3 blade=straw*(1.182-.291*vein);
	float glow=multiple_scatter(CAMERA_POSITION_WORLD);
	ALBEDO=blade*self_shade;
	ROUGHNESS=.716;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((self_shade)*mix(1.,sky_access,.73),.0,1.);
	AO_LIGHT_AFFECT=(.771)*mix(.606,1.,min(sky_access,1.));
	SPECULAR=.183;
	BACKLIGHT=blade*self_shade*.45;
	EMISSION=blade*glow*self_shade*self_shade;
}
