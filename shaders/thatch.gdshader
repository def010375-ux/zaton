shader_type spatial;
render_mode cull_disabled,world_vertex_coords,diffuse_lambert;
#include "res://shaders/estate.gdshaderinc"
#include "res://shaders/meadow.gdshaderinc"
uniform sampler2D sward:source_color,repeat_disable,filter_linear_mipmap;
varying vec2 tile;
varying float range_m;

void vertex(){
	vec4 traits=INSTANCE_CUSTOM;
	float index=floor(4.*traits.x);
	tile=vec2(mod(index,2.),floor(index*.5))*.5;
	vec4 pigmentation=stalk(VERTEX,NORMAL,MODEL_MATRIX,traits,UV2,1.-UV.y,CAMERA_POSITION_WORLD,53.);
	straw=pigmentation.rgb;
	self_shade=pigmentation.a;
	point_m=VERTEX;
	range_m=distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
}
void fragment(){
	vec4 plant=texture(sward,tile+(.011+.978*UV)*.5);
	float threshold=mix(.658,.249,smoothstep(1.4,16.,range_m));
	if(plant.a<threshold)discard;
	float luma=dot(plant.rgb,vec3(.33,.56,.11));
	vec3 stem=mix(straw*(.394+1.543*luma),plant.rgb,.35);
	float glow=multiple_scatter(CAMERA_POSITION_WORLD);
	float damp=.68+.41*self_shade;
	ALBEDO=stem*self_shade*damp*(.883+.311*plant.a);
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((self_shade)*mix(1.,sky_access,.73),.0,1.);
	AO_LIGHT_AFFECT=(.77)*mix(.606,1.,min(sky_access,1.));
	ROUGHNESS=.75;
	SPECULAR=.119;
	BACKLIGHT=stem*self_shade*.43;
	EMISSION=stem*glow*self_shade*self_shade;
}
